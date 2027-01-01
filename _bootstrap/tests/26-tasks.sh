#!/usr/bin/env bash
# Commitments were tracked in three places, in formats only a model kept in step. There is one list now,
# and a script does the bookkeeping. This installs it in a throwaway vault and uses it.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "=== 26-tasks ==="
python3 - "$ROOT" <<'PY'
import datetime as dt, json, re, subprocess, sys, tempfile
from pathlib import Path
root = Path(sys.argv[1])
counts = {True: 0, False: 0}
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    counts[bool(ok)] += 1
tmp = tempfile.TemporaryDirectory()
V = Path(tmp.name) / "a vault"
V.mkdir()
subprocess.run([sys.executable, root / "_bootstrap/write-files.py", V], check=True, capture_output=True)
L, D = V / "TASKS.md", V / "_system/data/tasks-done.md"
fresh = L.read_text()
day = lambda n: str(dt.date.today() + dt.timedelta(n))
def T(*a, body=None, done=None):
    """Run the installed script, first resetting the list when a body is given."""
    if body is not None:
        L.write_text(body, encoding="utf-8")
        D.write_text(done, encoding="utf-8") if done else D.unlink(missing_ok=True)
    return subprocess.run([sys.executable, V / "_system/scripts/tasks.py", *a], cwd="/", capture_output=True, text=True)
S = "---\nsuggested_days: 14\n---\n# Tasks\n\n## Mine\n{}\n## Waiting on others\n{}\n## Suggested\n{}"

# --- adding
check(T("check").stdout == "ok\n" and T("list").stdout == "0 open\n", "a new vault starts with a readable, empty list")
T("add", "Book the room", body=fresh)
T("add", "Alex: send the quote", "--section", "Waiting on others")
t = L.read_text()
check(t.index("## Mine") < t.index(f"- [ ] Book the room added:{day(0)}") < t.index("## Waiting") < t.index("Alex: send") < t.index("## Suggested"), "each task lands in its section, dated")
check("suggested_days: 14" in t and "Rename, reorder" in t, "the rest of the file is untouched")
before = L.read_text()
r = T("add", "book the room", "due:2027-03-01")
check("already there" in r.stdout and L.read_text() == before, "the same task is not added twice")
T("add", "Review Q1 budget"); T("add", "Review Q2 budget")
check("Q1" in L.read_text() and "Q2" in L.read_text(), "a different number is a different task")
before = L.read_text()
check(T("add", "Pay due:tomorrow").returncode and T("add", "x", "--section", "Nope").returncode and L.read_text() == before, "a bad date or section changes nothing")
T("add", "Water plants", body="# Tasks\n\n## Now\n- [ ] one\n\n## Later\n- [ ] two\n")
check("one\n- [ ] Water plants" in L.read_text(), "renamed sections work, and the first one is the default")

# --- reading
T(body=S.format(f"- [ ] plain\n- [ ] soon due:{day(3)}\n- [ ] urgent !high\n- [ ] late due:{day(-2)}\n- [x] gone\n", "- [ ] Alex: quote [[Projects/Offsite]]\n", ""), *["check"])
rows = T("list").stdout.splitlines()
check([next(w for w in ("late", "soon", "urgent", "plain", "Alex") if w in r) for r in rows[:-1]][:4] == ["late", "soon", "urgent", "plain"], "overdue, then due soon, then high priority, then the rest")
check("overdue 2d" in rows[0] and "due in 3d" in rows[1] and rows[-1] == "5 open", "lines say how late, and checked tasks are not open")
check("1 open" in T("list", "offsite").stdout and "1 open" in T("list", "alex").stdout, "any word filters, in any case")
js = json.loads(T("list", "--json").stdout)
check(len(js) == 5 and js[0]["due"] == day(-2) and js[0]["section"] == "Mine", "other apps can read it as JSON")

# --- finishing
T(body=S.format("- [ ] Call bank\n  ask about the fee\n- [ ] Call school\n", "", ""), *["check"])
before = L.read_text()
check(T("done", "call").returncode == 1 and L.read_text() == before, "an unclear match changes nothing")
T("done", "bank", "--why", "meeting 2027-01-01")
check("bank" not in L.read_text() and "the fee" not in L.read_text() and "Call school" in L.read_text(), "finishing one leaves the others")
check(f"- [x] {day(0)} Call bank (meeting 2027-01-01)\n  ask about the fee" in D.read_text(), "it is filed with its notes, date and reason")
check("already finished" in T("add", "Call bank").stdout and "bank" not in L.read_text(), "finished work is not reopened by an old source")
check("added" in T("add", "Call bank", "--again").stdout, "unless it is new work")
T("drop", "school")
check("- [-]" in D.read_text(), "a dropped task is kept and marked")

# --- nightly upkeep
old, new = day(-15), day(-14)
T("tidy", body=S.format(f"- [x] ticked by hand\n- [ ] mine added:{old}\n- [ ] no date\n", "", f"- [ ] stale added:{old}\n- [ ] fresh added:{new}\n- [ ] undated\n"))
t, d = L.read_text(), D.read_text()
check("ticked" not in t and "ticked" in d, "a box checked in any app is filed")
check("stale" not in t and "stale" in d and "fresh" in t and "undated" in t, "an ignored suggestion expires after 14 days, not before")
check("mine" in t and "no date" in t, "real tasks never expire")
T("tidy", body=S.format("", "", f"- [ ] a added:{day(-4)}\n").replace("14", "3"))
check("- [ ] a" not in L.read_text(), "the expiry is a setting")
r = T("check", body=S.format("- [ ] ok\n- [] broken box\n- [ ] x due:Friday\n- [ ] " + "w " * 200 + "\n", "", ""))
check(r.returncode == 1 and len(r.stdout.splitlines()) == 3, "check reports a broken box, a bad date and an essay")
check(T("tidy", body=S.format("- [ ] Café réservé 🎂\n", "", "")).returncode == 0 and "Café réservé 🎂" in L.read_text(), "accents and emoji survive")

# --- one list, everywhere
text = {p: p.read_text(errors="replace") for p in V.rglob("*") if p.is_file() and p.suffix in (".md", ".json", ".sh", ".py")}
check(not [p for p, x in text.items() if re.search(r"open[-_ ]loops?|action-items\.md|EXO_DONE", x, re.I)], "no installed file mentions the old lists")
w = V / "_system/workflows"
for name in ("meeting-notes", "nightly-synthesis", "cascade"):
    check("_system/workflows/tasks.md" in (w / f"{name}.md").read_text(), f"{name} follows the one set of task rules")
for name in ("daily-briefing", "week-ahead", "1on1-prep", "meeting-prep"):
    check("_system/scripts/tasks.py list" in (w / f"{name}.md").read_text() or "then `list`" in (w / f"{name}.md").read_text(), f"{name} reads the list through the script")
check("Gmail" not in (V / ".claude/settings.json").read_text() if (V / ".claude/settings.json").exists() else True, "no mail access is asked for")
print(f"\nResults: {counts[True]} passed, {counts[False]} failed")
sys.exit(bool(counts[False]))
PY
