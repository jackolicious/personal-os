#!/usr/bin/env bash
# Extract check-focus.py from Phase 8 and run it on real fixtures, including the templates Phase 2
# ships. A check tested only for its presence can be dead while looking installed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "=== 21-focus-file-check ==="
python3 - "$ROOT/_bootstrap/phases" <<'PY'
import datetime as dt, json, re, subprocess, sys, tempfile
from pathlib import Path

phases = Path(sys.argv[1])
p8 = (phases / "08-automation.md").read_text()
counts = {True: 0, False: 0}
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    counts[bool(ok)] += 1

found = re.search(r"\*\*`_system/scripts/check-focus\.py`\*\*\n\n```python\n(.*?)```", p8, re.S)
check(found, "Phase 8 ships check-focus.py")
tmp = tempfile.TemporaryDirectory()
vault = Path(tmp.name) / "vault with space"
script = vault / "_system/scripts/check-focus.py"
script.parent.mkdir(parents=True)
script.write_text(found.group(1) if found else "raise SystemExit(9)")

ago = lambda n: (dt.date.today() - dt.timedelta(days=n)).isoformat()
def run(**over):
    files = {"HEARTBEAT": f"## Current Focus\nShip v1\n\nLast Updated: {ago(14)}\n",
             "GOALS": f"- [ ] Hire\n\nLast Updated: {ago(90)}\n",
             "PILLARS": f"## Product Strategy\n**Keywords:** roadmap\n\nLast Updated: {ago(180)}\n", **over}
    for name, text in files.items():
        path = vault / f"{name}.md"
        path.unlink(missing_ok=True)
        if text is not None:
            path.write_text(text)
    r = subprocess.run([sys.executable, str(script)], capture_output=True, text=True)
    return r.returncode, r.stdout.splitlines(), r.stderr

check(run() == (0, [], ""), "silent when every file is at its age limit")
def flags(name, text, why, label):
    code, out, err = run(**{name: text})
    check(code == 1 and not err and len(out) == 1 and out[0].startswith(name + ".md:") and why in out[0], label)
flags("HEARTBEAT", f"Ship\nLast Updated: {ago(15)}\n", "15 days ago", "flags a focus 15 days old")
flags("GOALS", f"Hire\nLast Updated: {ago(91)}\n", "91 days ago", "flags goals 91 days old")
flags("PILLARS", f"Strategy\nLast Updated: {ago(181)}\n", "181 days ago", "flags pillars 181 days old")
flags("GOALS", "Hire\n", "no 'Last Updated", "flags a file with no date")
flags("GOALS", "Hire\nLast Updated: 2026-13-45\n", "invalid", "flags an impossible date without crashing")
flags("GOALS", None, "missing", "flags a missing file")

p2 = (phases / "02-root-files.md").read_text()
for name in ("HEARTBEAT", "GOALS", "PILLARS"):
    shipped = re.search(rf"### `{name}\.md`\n\n```markdown\n(.*?)```", p2, re.S).group(1)
    check("Last Updated: [DATE]" in shipped, f"the {name} template carries a date")
    flags(name, shipped.replace("[DATE]", ago(0)), "template text", f"flags the untouched {name} template")

p6 = (phases / "06-workflows.md").read_text()
brief = p6.split("### `_system/workflows/daily-briefing.md`")[1].split("### `_system/workflows/")[0]
cmd = "python3 _system/scripts/check-focus.py"
check(cmd in brief, "the daily briefing runs the check")
allow = [json.loads(b)["permissions"]["allow"] for b in re.findall(r"```json\n(.*?)```", p8, re.S) if '"permissions"' in b]
check(len(allow) == 1 and "Bash(python3 _system/scripts/*)" in allow[0], "the one settings block lets the headless briefing run it")

print(f"\nResults: {counts[True]} passed, {counts[False]} failed")
sys.exit(1 if counts[False] else 0)
PY
