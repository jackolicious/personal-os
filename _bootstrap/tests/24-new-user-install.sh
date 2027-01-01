#!/usr/bin/env bash
# Install as a new user would, in a throwaway home, and follow every pointer setup leaves behind.
# The old setup copied a note that pointed at files it never copied, and every text check passed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "=== 24-new-user-install ==="
python3 - "$ROOT" <<'PY'
import fnmatch, json, os, plistlib, re, subprocess, sys, tempfile
from pathlib import Path

root = Path(sys.argv[1])
counts = {True: 0, False: 0}
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    counts[bool(ok)] += 1

tmp = tempfile.TemporaryDirectory()
home = Path(tmp.name).resolve() / "new user"
bin_ = home / ".local/bin"
bin_.mkdir(parents=True)
def stub(name, body):
    (bin_ / name).write_text("#!/bin/bash\n" + body)
    (bin_ / name).chmod(0o755)
stub("claude", 'printf "%s\\n" "$PWD" "$@" > "$HOME/claude-got"\n')
stub("launchctl", 'echo "$*" >> "$HOME/launchctl-calls"\n[ "$1" != print ] || [ -f "$HOME/Library/LaunchAgents/com.personalos.loop.plist" ]\n')
ENV = {"HOME": str(home), "PATH": f"{bin_}:{os.environ['PATH']}", "LC_ALL": os.environ.get("LC_ALL", "en_US.UTF-8")}
def run(*cmd, cwd=home, stdin="", env=ENV):
    return subprocess.run([str(c) for c in cmd], cwd=cwd, input=stdin, capture_output=True, text=True, env=env)

# --- setup.sh -----------------------------------------------------------------------
vault = home / "My Vault"
r = run("bash", root / "setup.sh", vault)
check(r.returncode == 0, "setup works with a path and no questions, and no git identity")
boot = vault / "_bootstrap"
pointer = (vault / "personal-os-bootstrap.md").read_text() if r.returncode == 0 else ""
check("_bootstrap/README.md" in pointer and (boot / "README.md").exists(), "the starting note points at a file that was copied")
guide = (boot / "README.md").read_text() if (boot / "README.md").exists() else ""
wanted = re.findall(r"^\| `([\w-]+\.md)`", guide, re.M)
have = sorted(p.name for p in (boot / "phases").glob("*.md")) if boot.exists() else []
check(len(wanted) == 10 and wanted == have, "the guide lists exactly the phases that were copied")
check(not (boot / "tests").exists() and not (vault / "setup.sh").exists() and "Knowledge/" not in (vault / ".gitignore").read_text(),
      "developer files and the repo's own ignore list stay out of the vault")
check(not (home / "Library").exists() and not (home / "launchctl-calls").exists(), "setup starts nothing in the background")
last = r.stdout.strip().splitlines()[-1].strip() if r.stdout.strip() else "false"
run("bash", "-c", last)
got = (home / "claude-got").read_text().splitlines() if (home / "claude-got").exists() else []
check(got[:1] == [str(vault)] and "personal-os-bootstrap.md" in " ".join(got[1:]), "the printed command opens Claude in the vault and starts the install")

r = run("bash", root / "setup.sh", stdin="~/asked\n")
check(r.returncode == 0 and (home / "asked/_bootstrap/README.md").exists(), "setup works when it asks for the path")
check(run("bash", root / "setup.sh", vault).returncode != 0, "a folder with files in it is refused without a yes")
inside = root / "my-vault-test"
check(run("bash", root / "setup.sh", inside).returncode != 0 and not inside.exists(), "a vault inside the public clone is refused")

# --- The install order ----------------------------------------------------------------
steps = guide.split("# Bootstrap\n")[-1]
check("00-interview.md` yourself" in steps and steps.index("00-interview") < steps.index("**Personalize.**"), "the interview runs first, in the conversation")
named = [p for p in re.findall(r"`([\w./-]+\.(?:md|json|sh))`", steps.split("**Personalize.**")[-1]) if "/" in p or p.isupper()]
check(named and all((vault / p).exists() for p in named), "every file Claude is told to fill in exists")

p8 = (root / "_bootstrap/phases/08-automation.md").read_text()
def script(mark):
    found = [b for b in re.findall(r"```bash\n(#!.*?\n)```\n", p8, re.S) if mark in b]
    return found[0] if len(found) == 1 else "exit 9\n"
auto = lambda verb: run("bash", "_system/scripts/automation.sh", verb, cwd=vault)
plist = home / "Library/LaunchAgents/com.personalos.loop.plist"
loop = script("Personal OS, persistent automation loop")

# --- The files setup wrote -----------------------------------------------------------------
sys.path.insert(0, str(root / "_bootstrap"))
import importlib.util
spec = importlib.util.spec_from_file_location("write_files", root / "_bootstrap/write-files.py")
writer = importlib.util.module_from_spec(spec); sys.dont_write_bytecode = True; spec.loader.exec_module(writer)
shipped = writer.files(root / "_bootstrap/phases")
marks = {m for p in (root / "_bootstrap/phases").glob("0[1-8]*.md") for l in p.read_text().splitlines() if (m := (writer.MARK.match(l) or [None, None])[1])}
absent = sorted(m for m in marks if "[" not in m and m not in shipped)
check(not absent, f"every file a phase names has content {absent or ''}")
commands = list((vault / ".claude/commands").glob("*.md"))
asked = {w for c in commands for w in re.findall(r"_system/workflows/[\w-]+\.md", c.read_text())}
check(len(commands) == 20 and all((vault / w).exists() for w in asked), "every command's workflow is installed")
check("## Step 4: Log" in (vault / "_system/workflows/cascade.md").read_text(), "a workflow with nested code blocks is installed whole")
fences = [p.name for p in vault.rglob("*.md") if "_bootstrap" not in p.parts and p.name != "personal-os-bootstrap.md" and len(re.findall(r"^\s*```", p.read_text(), re.M)) % 2]
check(not fences, f"no installed file ends mid-block {fences or ''}")
rows = [p for p in vault.rglob("_index.md") if re.search(r"^\| .*20\d\d-", p.read_text(), re.M)]
check(not rows, "the indexes start empty, with no example rows")
allow = json.loads((vault / ".claude/settings.json").read_text())["permissions"]["allow"]
used = {c for p in (vault / "_system/workflows").glob("*.md") for c in re.findall(r"(?:python3|bash) _system/scripts/[\w-]+\.\w+", p.read_text())}
ok = lambda c: any(fnmatch.fnmatch(c, a[5:-1]) or fnmatch.fnmatch(c + " ", a[5:-1]) for a in allow if a.startswith("Bash("))
check(used and all(ok(c) for c in used), f"overnight runs may use every script the workflows call {sorted(c for c in used if not ok(c)) or ''}")
bad = [p.name for p in [vault / "run-nightly.sh", *vault.glob("_system/scripts/*.sh"), *vault.glob(".claude/hooks/*.sh")]
       if run("bash", "-n", p).returncode or not os.access(p, os.X_OK)]
check(not bad and (vault / "run-nightly.sh").exists(), "every shell script parses and is executable")
check(run(sys.executable, "_system/scripts/memory.py", "check", cwd=vault).stdout == "ok\n", "a new vault reports itself healthy")
line = next((l.strip() for l in loop.splitlines() if '"$QUEUE.sorted"' in l), "false")
(home / "q").write_text("/v/Inbox/2026-12-31 b.md\n/v/Inbox/transcripts/2026-12-17 a.md\n/v/Inbox/2026-12-30 c.md\n")
run("bash", "-c", line, env={**ENV, "QUEUE": str(home / "q")})
check(re.findall(r"12-\d\d", (home / "q").read_text()) == ["12-17", "12-30", "12-31"], "meetings are processed oldest first, whatever folder they are in")
notes = (vault / "_system/workflows/meeting-notes.md").read_text()
check("YYYY-MM-DD-raw.md" in notes and "Never overwrite a raw copy" in notes, "two 1on1s with one person keep both transcripts")
check('"made_by"' in (vault / "_system/data/CLAUDE.md").read_text() and "_system/workflows/tasks.md" in notes and (vault / "_system/workflows/tasks.md").exists(), "the entry formats and task rules are installed where workflows can read them")
torn = [p.name for p in vault.rglob("*") if p.is_file() and re.search(r"^(<{7} |={7}$|>{7} )", p.read_text(errors="replace"), re.M)]
check(not torn, f"no installed file holds a merge conflict {torn or ''}")
check((vault / "People/pronouns.md").exists() and "People/pronouns.md" in (vault / "CLAUDE.md").read_text(), "stated pronouns have a home, and the root rules point to it")
(vault / "People/pronouns.md").write_text("| Name | Pronouns | Source |\n|---|---|---|\n| Ana Li | she/her | Ana |\n")
def guessed(text):
    (home / "n.md").write_text(text)
    return subprocess.run(["python3", str(vault / "_system/scripts/check-pronouns.py"), str(home / "n.md")], capture_output=True, text=True).returncode
check([guessed(t) for t in ("Ana said she will", "Ana said he will", "Devon said he will", "Devon said they will")] == [0, 1, 1, 0],
      "a he or she with no stated pronouns behind it is reported")
named = [p.name for p in vault.rglob("*") if p.is_file() and re.search(r"\bJack\b", p.read_text(errors="replace"))]
check(not named, f"nothing installed names the framework's author {named or ''}")
mine = home / "mine"; mine.mkdir(); (mine / "GOALS.md").write_text("my goals")
r = run("bash", root / "setup.sh", stdin=f"{mine}\ny\n")
check(r.returncode == 0 and (mine / "GOALS.md").read_text() == "my goals" and "kept your existing: GOALS.md" in r.stdout, "existing files are kept, and named")
check("setup.sh` is in" in steps and "setup.sh` is in" in pointer, "the install refuses to run in the public clone")

# --- The background job -----------------------------------------------------------------

(vault / "run-nightly.sh").unlink()
check(auto("on").returncode != 0 and not plist.exists(), "the job refuses to start before the install is finished")
(vault / "run-nightly.sh").write_text("#!/bin/bash\n")
r = auto("on")
job = plistlib.loads(plist.read_bytes()) if plist.exists() else {}
found = run("/bin/bash", "-c", "command -v claude", env={"HOME": str(home), "PATH": job.get("EnvironmentVariables", {}).get("PATH", "/bin")})
check(r.returncode == 0 and found.stdout.strip() == str(bin_ / "claude"), "the job finds claude in ~/.local/bin")
check(job.get("ProgramArguments", [""])[-1] == str(vault / "run-nightly.sh"), "the job runs this vault's loop, on a path with a space")
check(auto("status").stdout.strip() == "on", "status says on")
check(auto("off").returncode == 0 and not plist.exists() and auto("status").stdout.strip() == "off", "off removes it")

# --- The nightly scan finds what people are told to export ---------------------------------
m = re.search(r'find "\$VAULT_DIR/Inbox" .*?(?=\| while)', loop, re.S)
inbox = home / "scan/Inbox"
for f in ("top.md", "transcripts/2027-01-04 Standup.md", "pdfs/a.pdf", "CLAUDE.md", "_index.md", "_archive/old.md", "_archive/transcripts/older.md", ".DS_Store"):
    (inbox / f).parent.mkdir(parents=True, exist_ok=True)
    (inbox / f).write_text("x")
out = run("bash", "-c", m.group(0) if m else "false", env={**ENV, "VAULT_DIR": str(home / "scan")}).stdout
check(sorted(Path(l).relative_to(inbox).as_posix() for l in out.splitlines()) == ["pdfs/a.pdf", "top.md", "transcripts/2027-01-04 Standup.md"],
      "the scan takes transcripts in subfolders and leaves the rules, indexes and archive alone")
stale = [p.name for p in (root / "_bootstrap/phases").glob("*.md") if "Inbox/archive" in p.read_text()]
check(not stale, "every workflow archives to the one folder the scan skips")

print(f"\nResults: {counts[True]} passed, {counts[False]} failed")
sys.exit(1 if counts[False] else 0)
PY
