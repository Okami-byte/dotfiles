# Kitty watcher: swap kitty's icon to match the macOS light/dark appearance.
# Loaded globally via `watcher appearance_icon.py` in kitty.conf.
#
# Uses kitty's own Cocoa helpers, so the running Dock icon updates live
# (no LaunchAgent, no `killall Dock`), and the app bundle icon is updated
# too so Finder / the pinned Dock icon match while kitty is closed.

import os
import subprocess
import sys
from typing import Any

from kitty.boss import Boss
from kitty.window import Window

ICON_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "icons")
ICONS = {
    True: os.path.join(ICON_DIR, "dark-kitty.icns"),
    False: os.path.join(ICON_DIR, "light-kitty.icns"),
}

_current: bool | None = None


def _bundle_path() -> str | None:
    exe_dir = getattr(sys, "kitty_run_data", {}).get("bundle_exe_dir")
    # .../kitty.app/Contents/MacOS -> .../kitty.app
    return os.path.dirname(os.path.dirname(exe_dir)) if exe_dir else None


def _system_is_dark() -> bool:
    r = subprocess.run(
        ["defaults", "read", "-g", "AppleInterfaceStyle"],
        capture_output=True,
        text=True,
    )
    return r.stdout.strip() == "Dark"


def _apply(is_dark: bool) -> None:
    global _current
    if is_dark == _current:  # event fires once per window; only act once
        return
    icon = ICONS[is_dark]
    if not os.path.exists(icon):
        return
    from kitty.fast_data_types import cocoa_set_app_icon, cocoa_set_dock_icon

    cocoa_set_dock_icon(icon)
    bundle = _bundle_path()
    if bundle:
        cocoa_set_app_icon(icon, bundle)
    _current = is_dark


def on_load(boss: Boss, data: dict[str, Any]) -> None:
    _apply(_system_is_dark())


def on_color_scheme_preference_change(
    boss: Boss, window: Window, data: dict[str, Any]
) -> None:
    if data.get("via_escape_code"):  # a program changed it, not macOS
        return
    _apply(bool(data.get("is_dark")))
