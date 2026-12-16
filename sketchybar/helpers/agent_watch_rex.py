#!/usr/bin/env python3
"""Push Rex coding-agent status to sketchybar (Rex twin of agent_watch.py).

Usage:
  agent_watch_rex.py <sketchybar_event> [sketchybar_bin] [rex_bin]   watch
  agent_watch_rex.py --list [rex_bin]                               print JSON
  agent_watch_rex.py --focus <session_id> <block_id> [rex_bin]      focus pane

Status source: Rex's program_status block method. Agents such as Claude Code
report idle / working / done / blocked / error with OSC 7501, and Rex keeps
one record per report. A terminal with no record isn't running an agent.

Watch: list agents -> trigger <event> with a summary -> block on
`rex events --all` until a program_status / exit / session event arrives ->
re-list. A periodic timeout re-lists anyway, so nothing can go stale.

Trigger env vars: STATUS (most urgent: blocked > working > done > idle >
unknown, or "none"), COUNT (agents in that status), TOTAL (all agents).
"""

import json
import re
import signal
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import unquote, urlparse

PRIORITY = ["blocked", "working", "done", "idle", "unknown"]
RESYNC_SECS = 60  # re-list even without events, as a safety net
RETRY_SECS = 5  # Rex server not reachable: try again after this long
DEBOUNCE_SECS = 0.15  # let bursts of events settle before re-listing

# Rex states -> ours. "error" needs attention just like "blocked".
STATE_MAP = {"idle": "idle", "working": "working", "done": "done", "blocked": "blocked", "error": "blocked"}
# Block events that can change the agent list; anything else (titles, ports,
# bells) is ignored. Non-block events (sessions/windows/blocks coming and
# going) always count.
WAKE_BLOCK_EVENTS = {"program_status_changed", "program_status_removed", "child_exited"}
TERMINAL = "com.superlogical.terminal"
# Claude prefixes its title with a status glyph (✳ or a braille spinner).
TITLE_GLYPH_RE = re.compile(r"^[⠀-⣿✳✻✢·*✶✽]+\s*")

REX = "rex"
children = []  # `rex events` processes, killed when we are


def rex(*args, timeout=5):
    out = subprocess.run([REX, "--autostart=false", *args], capture_output=True, text=True, timeout=timeout)
    if out.returncode != 0:
        raise ConnectionError(out.stderr.strip() or "rex failed")
    return json.loads(out.stdout) if out.stdout.strip() else {}


def block_call(block_id, method):
    try:
        return rex("block", "call", "-b", block_id, method)
    except (ConnectionError, ValueError, subprocess.TimeoutExpired):
        return {}


def pick_record(records):
    """The root record if there is one, else the most urgent record."""
    if not records:
        return None
    root = next((r for r in records if not r.get("id")), None)
    if root:
        return root
    rank = {s: i for i, s in enumerate(PRIORITY)}
    return min(records, key=lambda r: rank.get(STATE_MAP.get(r.get("state"), "idle"), len(PRIORITY)))


def path_from_url(url):
    return unquote(urlparse(url).path) if url.startswith("file://") else url


def list_agents(details=False):
    sessions = rex("ls", "--json").get("sessions", [])

    def blocks_of(s):
        try:
            blocks = rex("block", "ls", "-s", s["session_id"], "--json").get("blocks", [])
        except (ConnectionError, ValueError, subprocess.TimeoutExpired):
            return []
        return [(s, b) for b in blocks if b.get("creator_name") == TERMINAL]

    def agent_of(pair):
        s, b = pair
        rec = pick_record(block_call(b["block_id"], "program_status").get("records"))
        if not rec:
            return None
        agent = {
            "pane_id": b["block_id"],
            "window_id": b.get("window_id", ""),
            "session_id": s["session_id"],
            "session": s.get("label") or "",
            "agent": rec.get("effective_app") or rec.get("app") or (rec.get("owner") or {}).get("name") or "agent",
            "agent_status": STATE_MAP.get(rec.get("state"), "idle"),
            "msg": rec.get("msg", ""),
        }
        if details:
            title = block_call(b["block_id"], "title").get("title", "")
            agent["title"] = TITLE_GLYPH_RE.sub("", title).strip() or rec.get("title", "")
            agent["cwd"] = path_from_url(block_call(b["block_id"], "pwd").get("pwd", ""))
        return agent

    with ThreadPoolExecutor(max_workers=8) as pool:
        pairs = [p for ps in pool.map(blocks_of, sessions) for p in ps]
        agents = [a for a in pool.map(agent_of, pairs) if a]

    rank = {s: i for i, s in enumerate(PRIORITY)}
    agents.sort(key=lambda a: rank.get(a["agent_status"], len(PRIORITY)))
    return agents


def summarize(agents):
    counts = {}
    for a in agents:
        counts[a["agent_status"]] = counts.get(a["agent_status"], 0) + 1
    top = next((p for p in PRIORITY if counts.get(p)), "none")
    return {"STATUS": top, "COUNT": counts.get(top, 0), "TOTAL": len(agents)}


def trigger(sketchybar, event, summary, last):
    if summary == last:
        return last
    subprocess.run(
        [sketchybar, "--trigger", event] + [f"{k}={v}" for k, v in summary.items()],
        check=False,
    )
    return summary


def is_wake_event(ev):
    if ev.get("type") != "session_event":
        return ev.get("type") not in ("client_joined", "client_left", "client_changed")
    inner = ev.get("payload", {}).get("event", {})
    # Every `rex` call we make connects a client to the session; waking on
    # those makes each re-list trigger the next one (a busy loop in the server).
    if inner.get("type") in ("client_connected", "client_disconnected"):
        return False
    if inner.get("type") != "block_event":
        return True
    return inner.get("payload", {}).get("name") in WAKE_BLOCK_EVENTS


def follow_events(wake, alive):
    """Run `rex events --all --json`, setting wake on relevant events."""
    proc = subprocess.Popen(
        [REX, "--autostart=false", "events", "--all", "--json"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
    )
    children.append(proc)
    try:
        for line in proc.stdout:
            try:
                if is_wake_event(json.loads(line)):
                    wake.set()
            except ValueError:
                continue
    finally:
        proc.kill()
        children.remove(proc)
        alive.clear()
        wake.set()


def stop(*_):
    for proc in list(children):
        proc.kill()
    sys.exit(0)


def watch(event, sketchybar):
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    wake, alive = threading.Event(), threading.Event()
    last = None
    while True:
        if not alive.is_set():
            alive.set()
            threading.Thread(target=follow_events, args=(wake, alive), daemon=True).start()
        try:
            last = trigger(sketchybar, event, summarize(list_agents()), last)
            delay = RESYNC_SECS
        except (OSError, ConnectionError, ValueError, subprocess.TimeoutExpired):
            last = trigger(sketchybar, event, {"STATUS": "none", "COUNT": 0, "TOTAL": 0}, last)
            delay = RETRY_SECS
        if wake.wait(delay):
            wake.wait(DEBOUNCE_SECS)
            wake.clear()


def focus(session_id, block_id):
    """Focus the block in its session, then show that session in the Rex app."""
    subprocess.run([REX, "--autostart=false", "focus", "-s", session_id, block_id], capture_output=True, timeout=5)
    try:
        clients = rex("client", "ls", "--json").get("clients", [])
    except (ConnectionError, ValueError, subprocess.TimeoutExpired):
        clients = []
    apps = [c for c in clients if c.get("info", {}).get("kind") == "app" and c.get("connection_state") == "connected"]
    for c in apps[-1:]:  # most recently connected app window
        subprocess.run(
            [REX, "--autostart=false", "-C", c["client_id"], "do", "session.select", f"session_id={session_id}"],
            capture_output=True,
            timeout=5,
        )


def main():
    global REX
    args = sys.argv[1:]
    if args and args[0] == "--list":
        REX = args[1] if len(args) > 1 else REX
        try:
            agents = list_agents(details=True)
        except (OSError, ConnectionError, ValueError, subprocess.TimeoutExpired):
            agents = []
        print(json.dumps({"agents": agents}))
        return
    if args and args[0] == "--focus":
        REX = args[3] if len(args) > 3 else REX
        focus(args[1], args[2])
        return

    event = args[0] if args else "agents_update"
    sketchybar = args[1] if len(args) > 1 else "sketchybar"
    REX = args[2] if len(args) > 2 else REX
    watch(event, sketchybar)


if __name__ == "__main__":
    main()
