#!/usr/bin/env python3
"""List open reminders that are overdue or due today, for sketchybar.

Reads the Reminders databases directly (read-only), so the Reminders app is
never launched. All stores are read, one per account.

Usage:
  reminders_check.py    print JSON

Output: {"overdue": n, "today": n,
         "items": [{"title", "when", "overdue"}...]}  overdue first, then by due time
"""

import glob
import json
import os
import sqlite3
from datetime import date, datetime, timezone

STORES = "~/Library/Group Containers/group.com.apple.reminders/Container_v1/Stores/*.sqlite"
MAC_EPOCH = 978307200  # 2001-01-01, where Core Data dates start

QUERY = """
    SELECT ZTITLE, ZDUEDATE, ZALLDAY FROM ZREMCDREMINDER
    WHERE ZCOMPLETED = 0 AND ZMARKEDFORDELETION = 0 AND ZDUEDATE IS NOT NULL
"""


def open_reminders():
    for path in glob.glob(os.path.expanduser(STORES)):
        try:
            with sqlite3.connect(f"file:{path}?mode=ro", uri=True) as db:
                yield from db.execute(QUERY).fetchall()
        except sqlite3.Error:
            pass  # a store without reminders tables


def classify(title, due, all_day, now, today):
    """(overdue, when) for a reminder due by today, or None if it's later."""
    if all_day:
        # All-day reminders are stored as midnight UTC of their date
        day = datetime.fromtimestamp(due + MAC_EPOCH, timezone.utc).date()
        if day > today:
            return None
        return day < today, ("today" if day == today else day.strftime("%b %-d"))

    at = datetime.fromtimestamp(due + MAC_EPOCH)  # local time
    if at.date() > today:
        return None
    when = at.strftime("%H:%M") if at.date() == today else at.strftime("%b %-d")
    return at < now, when


def main():
    now, today = datetime.now(), date.today()
    items = []
    for title, due, all_day in open_reminders():
        found = classify(title, due, all_day, now, today)
        if found:
            overdue, when = found
            items.append({"title": title or "(untitled)", "when": when, "overdue": overdue, "due": due})

    items.sort(key=lambda i: (not i["overdue"], i["due"]))
    for i in items:
        del i["due"]
    overdue = sum(i["overdue"] for i in items)
    print(json.dumps({"overdue": overdue, "today": len(items) - overdue, "items": items}))


if __name__ == "__main__":
    main()
