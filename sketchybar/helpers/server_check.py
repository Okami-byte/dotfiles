#!/usr/bin/env python3
"""Check whether servers answer on their SSH port, and how fast.

Usage:
  server_check.py [--netbird <bin>] <ssh alias>...    print JSON for sketchybar

Each alias is resolved through `ssh -G`, so host and port come from
~/.ssh/config and no address has to live in this repo. A TCP connect to the
SSH port is the check: it proves sshd is reachable even on hosts that drop
ping, and its time is the latency.

With --netbird, NetBird's own state is reported too, so the bar can tell
"NetBird dropped" apart from "the servers are down".

Output: {"servers": [{"name", "up", "ms"}...], "down": <count>,
         "vpn": {"name": "NetBird", "connected": bool} (with --netbird only)}
"""

import json
import socket
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

TIMEOUT_SECS = 3


def resolve(alias):
    """(hostname, port) for an ssh alias, as ssh itself would connect."""
    out = subprocess.run(
        ["ssh", "-G", alias], capture_output=True, text=True, timeout=TIMEOUT_SECS
    ).stdout
    opts = dict(line.split(" ", 1) for line in out.splitlines() if " " in line)
    return opts.get("hostname", alias), int(opts.get("port", 22))


def check(alias):
    result = {"name": alias, "up": False, "ms": None}
    try:
        host, port = resolve(alias)
        start = time.monotonic()
        with socket.create_connection((host, port), timeout=TIMEOUT_SECS):
            result["ms"] = round((time.monotonic() - start) * 1000)
            result["up"] = True
    except (OSError, subprocess.SubprocessError, ValueError):
        pass
    return result


def netbird_connected(netbird):
    try:
        out = subprocess.run(
            [netbird, "status", "--json"], capture_output=True, text=True, timeout=TIMEOUT_SECS
        ).stdout
        return bool(json.loads(out).get("management", {}).get("connected"))
    except (OSError, subprocess.SubprocessError, ValueError):
        return False


def main():
    args = sys.argv[1:]
    netbird = None
    if args[:1] == ["--netbird"]:
        netbird, args = args[1], args[2:]

    with ThreadPoolExecutor(max_workers=len(args) + 1) as pool:
        vpn = pool.submit(netbird_connected, netbird) if netbird else None
        servers = list(pool.map(check, args))

    result = {"servers": servers, "down": sum(not s["up"] for s in servers)}
    if vpn:
        result["vpn"] = {"name": "NetBird", "connected": vpn.result()}
    print(json.dumps(result))


if __name__ == "__main__":
    main()
