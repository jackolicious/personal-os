#!/usr/bin/env bash
# A project's state page was described but no workflow ever wrote to it, so it went stale on day one.
# Both inputs, meetings and conversations, must update it, by rules that live in one place.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "=== 25-project-state ==="
python3 - "$ROOT/_bootstrap/phases" <<'PY'
import re, sys
from pathlib import Path
d = Path(sys.argv[1])
p3, p6 = (d / "03-claude-md.md").read_text(), (d / "06-workflows.md").read_text()
counts = {True: 0, False: 0}
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    counts[bool(ok)] += 1
def part(text, start, end):
    return text.split(start, 1)[1].split(end, 1)[0] if start in text else ""
rules = part(p3, "### `Projects/CLAUDE.md`", "### `Decisions/CLAUDE.md`")
night = part(p6, "### `_system/workflows/nightly-synthesis.md`", "### `_system/workflows/career-evidence.md`")
meetings = part(night, "### Step 4.5", "### Step 5.0")
chats = part(night, "### Step 12", "### What counts")
briefing = part(p6, "### `_system/workflows/daily-briefing.md`", "2. **Open loops triage**")
for s in ("## Where it stands", "## Next", "## Decisions", "## History", "**Outcome:**"):
    check(s in rules, f"a project page has {s}")
for name, step in (("meetings", meetings), ("conversations", chats)):
    check("update rules in `Projects/CLAUDE.md`" in step, f"{name} update project state by the shared rules")
check("anything a project's own files record" not in chats, "conversations no longer skip project state")
check("not in the wiki as well" in chats, "a project fact has one home")
check("Create a project only when the vault owner" in rules and "Another speaker's request" in rules, "only the owner can start or redirect a project")
check("Steps 4-11" in (d / "08-automation.md").read_text(), "the nightly pass covers Step 4.5")
check("`Projects/CLAUDE.md`" in briefing, "the briefing reads what each project needs next")
check("product-strategy" not in rules, "a new vault starts with no invented project")
print(f"\nResults: {counts[True]} passed, {counts[False]} failed")
sys.exit(1 if counts[False] else 0)
PY
