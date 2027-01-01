#!/usr/bin/env bash
# Extract the conversation memory scripts from Phase 8 and run them against fixture conversations.
# The failure this guards against is silent: a memory job that skips, repeats or never runs looks
# the same as one with nothing to say.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "=== 23-conversation-memory ==="
python3 - "$ROOT/_bootstrap/phases" <<'PY'
import datetime as dt, json, os, re, subprocess, sys, tempfile
from pathlib import Path

phases = Path(sys.argv[1])
p8 = (phases / "08-automation.md").read_text()
counts = {True: 0, False: 0}
def check(ok, label):
    print(("PASS: " if ok else "FAIL: ") + label)
    counts[bool(ok)] += 1
def shipped(name, lang, mark):
    blocks = [x for x in re.findall(rf"```{lang}\n(#!.*?\n)```\n", p8, re.S) if mark in x]
    check(len(blocks) == 1, f"Phase 8 ships {name}")
    return blocks[0] if blocks else "exit 9\n"
SCRIPTS = {"memory.py": shipped("memory.py", "python", "Conversation memory for this vault"),
           "memory-pass.sh": shipped("memory-pass.sh", "bash", "Each batch gets a fresh claude call"),
           "with-timeout.sh": shipped("with-timeout.sh", "bash", "# Portable command timeout")}

tmp = tempfile.TemporaryDirectory()
NOW = dt.datetime.now(dt.timezone.utc)
stamp = lambda minutes_ago: (NOW - dt.timedelta(minutes=minutes_ago)).strftime("%Y-%m-%dT%H:%M:%S.000Z")

class Vault:
    n = 0
    def __init__(self, conversations=None):
        Vault.n += 1
        self.home = Path(tmp.name).resolve() / f"home {Vault.n}"
        self.dir = self.home / "My Drive/vault"
        for d in ("_system/scripts", "_system/data", "_system/briefings", "Knowledge/wiki"):
            (self.dir / d).mkdir(parents=True)
        (self.dir / "Knowledge/wiki/_index.md").write_text("| Page | Concepts |\n|---|---|\n")
        for name, body in SCRIPTS.items():
            (self.dir / "_system/scripts" / name).write_text(body)
        if conversations:
            self.data("memory-config.json", json.dumps({"conversations": conversations}))
        self.slug = re.sub(r"[^A-Za-z0-9]", "-", str(self.dir))
    def data(self, name, text):
        (self.dir / "_system/data" / name).write_text(text)
    def state(self):
        return json.loads((self.dir / "_system/data/memory-state.json").read_text())
    def chat(self, rows, project=None, name="aaaaaaaa-1"):
        d = self.home / ".claude/projects" / (project or self.slug)
        d.mkdir(parents=True, exist_ok=True)
        with (d / f"{name}.jsonl").open("a") as f:
            for i, (minutes, text, extra) in enumerate(rows):
                f.write(json.dumps({"type": "user", "uuid": f"{name}-{minutes}-{i}", "timestamp": stamp(minutes),
                                    "message": {"content": text}, **extra}) + "\n")
    def run(self, *cmd, **env):
        e = {k: v for k, v in os.environ.items() if k not in ("CLAUDE_CONFIG_DIR", "PERSONAL_OS_LOOP")}
        return subprocess.run(cmd, cwd=self.dir, capture_output=True, text=True, env={**e, "HOME": str(self.home), **env})
    def m(self, *args, **env):
        return self.run(sys.executable, "_system/scripts/memory.py", *args, **env)
    def feed(self, *args):
        r = self.m("feed", *args)
        if r.returncode:
            return r, None, ""
        info = json.loads(r.stdout)
        return r, info, Path(info["file"]).read_text()
    def age(self, days):
        t = (NOW - dt.timedelta(days=days)).timestamp()
        os.utime(self.dir / "_system/scripts/memory.py", (t, t))

# --- What it may read ---------------------------------------------------------
for choice, wants in ((None, (True, False)), ("vault", (True, False)), ("all", (True, True))):
    v = Vault(choice)
    v.chat([(9, "said in the vault", {})])
    v.chat([(8, "said elsewhere", {})], project="-other", name="bbbbbbbb-1")
    _, _, text = v.feed()
    check(("said in the vault" in text, "said elsewhere" in text) == wants, f"scope {choice or 'unset'} reads only what it may")
v = Vault("off"); v.chat([(9, "private", {})])
check(v.m("feed").returncode == 3 and not (v.home / ".cache").exists(), "scope off reads and writes nothing")
v = Vault("everything"); v.chat([(9, "private", {})])
r = v.m("feed")
check(r.returncode not in (0, 3) and "must be" in r.stderr, "an unknown scope is refused, not guessed")

# --- What reaches the feed ----------------------------------------------------
v = Vault()
v.chat([(9, "keep me <system-reminder>hidden</system-reminder>", {}), (8, "subagent text", {"isSidechain": True}),
        (7, "the password is hunter2secret ok", {}), (6, "key ghp_abcdefghijklmnop1234", {})])
_, info, text = v.feed()
check("keep me" in text and "hidden" not in text and "subagent text" not in text, "injected and subagent text is dropped")
check("hunter2secret" not in text and "ghp_abc" not in text, "typed secrets are redacted")
check(not Path(info["file"]).is_relative_to(v.dir), "raw text stays out of the vault")
check(oct(Path(info["file"]).stat().st_mode)[-3:] == "600", "only the user can read the feed")

# --- Nothing is skipped or repeated across batches ------------------------------
v = Vault()
v.chat([(60 - i // 3, f"message-{i:02d} " + "x" * 400, {}) for i in range(30)])   # three share each timestamp
seen, more = [], True
while more:
    _, info, text = v.feed("--max-kb", "2")
    seen += re.findall(r"message-\d\d", text)
    more = info["more_waiting"]
    v.m("commit", "--through", info["through"], "--saved", "1", "--note", "t")
check(sorted(seen) == [f"message-{i:02d}" for i in range(30)], "batches cover every message once")
done = v.state()["through"]
check(v.m("commit", "--through", stamp(600), "--saved", "0", "--note", "t").returncode != 0, "commit refuses to go backward")
check(v.m("commit", "--through", stamp(-600), "--saved", "0", "--note", "t").returncode != 0, "commit refuses the future")
check(v.state()["through"] == done, "a refused commit changes nothing")

# --- Silence gets reported ------------------------------------------------------
v = Vault()
check(v.m("check").stdout == "ok\n", "a fresh install is healthy")
v.age(5)
out = v.m("check").stdout
check("loop looks stopped" in out and "no conversations saved" in out, "a loop that never ran is reported")
(v.dir / "_system/briefings" / f"{dt.date.today()}.md").write_text("x")
check(v.m("feed").returncode == 3 and v.m("check").stdout == "ok\n", "a quiet night counts as a success")
v.age(9)
v.data("memory-state.json", json.dumps({"through": "", "last_success": (dt.datetime.now() - dt.timedelta(days=4)).isoformat()}))
check("no conversations saved for 4 days" in v.m("check", "--hook").stdout, "the session-start hook reports it")
check(v.m("check", "--hook", PERSONAL_OS_LOOP="1").stdout == "", "the hook stays silent inside the loop")
v.data("memory-config.json", '{"conversations": "off"}')
check(v.m("check").stdout == "ok\n", "no memory alarm for a user who turned it off")
(v.dir / "Knowledge/wiki/lost.md").write_text("see [[nowhere]]\n")
out = v.m("check").stdout
check(all(s in out for s in ("missing from", "needs last_updated", "broken link")), "wiki upkeep problems are reported")

# --- The batch runner -------------------------------------------------------------
STUB = """#!/bin/bash
echo "$*" >> "$HOME/calls"
[ "$STUB_MODE" = fail ] && exit 1
[ "$STUB_MODE" = lazy ] && exit 0
T=$(python3 _system/scripts/memory.py feed --max-kb 60 | python3 -c 'import json,sys; print(json.load(sys.stdin)["through"])')
python3 _system/scripts/memory.py commit --through "$T" --saved 1 --note stub
"""
def drive(mode, messages=40, **env):
    v = Vault()
    v.chat([(90 - i, f"m{i} " + "x" * 5000, {}) for i in range(messages)])
    b = v.home / "bin"; b.mkdir()
    (b / "claude").write_text(STUB); (b / "claude").chmod(0o755)
    r = v.run("bash", "_system/scripts/memory-pass.sh", STUB_MODE=mode, PATH=f"{b}:{os.environ['PATH']}", **env)
    calls = (v.home / "calls").read_text().splitlines()
    return v, r.returncode, calls
v, rc, calls = drive("good")
check(rc == 0 and len(calls) == 4 and v.m("feed").returncode == 3, "the runner drains a backlog in batches")
check(all("--no-session-persistence" in c for c in calls), "its own sessions leave no conversation to re-read")
check(list((v.dir / "_system/backups").iterdir()), "the wiki is copied before anything writes to it")
_, rc, calls = drive("good", MEMORY_MAX_BATCHES="2")
check(rc == 0 and len(calls) == 2, "a long backlog stops at the nightly limit")
for mode in ("lazy", "fail"):
    _, rc, calls = drive(mode)
    check(rc != 0 and len(calls) == 1, f"a {mode} batch fails the pass without repeating it")

# --- The wiring ---------------------------------------------------------------------
loop = p8.split("## Step 1: Create `run-nightly.sh`")[1].split("## Step 1b")[0]
calls = re.findall(r"claude --model [^\n]*", loop)
check(calls and all("--no-session-persistence" in c for c in calls), "no loop call saves a conversation")
check("export PERSONAL_OS_LOOP=1" in loop and "memory-pass.sh" in loop, "the loop runs the pass and silences the hook")
snippets = [json.loads(b) for b in re.findall(r"```json\n(.*?)```", p8, re.S) if '"permissions"' in b]
check(all("Bash(python3 _system/scripts/memory.py *)" in s["permissions"]["allow"] for s in snippets), "settings allow the script")
hooks = [h["command"] for s in snippets for g in s.get("hooks", {}).get("SessionStart", []) for h in g["hooks"]]
check(len(hooks) == 1, "settings install one session-start hook")
v = Vault(); v.age(5)
r = v.run("sh", "-c", hooks[0] if hooks else "exit 9", CLAUDE_PROJECT_DIR=str(v.dir))
check(r.returncode == 0 and "VAULT PROBLEM" in r.stdout, "the installed hook command works on a path with a space")
check("**Q8:**" in (phases / "00-interview.md").read_text(), "the interview asks what it may read")

print(f"\nResults: {counts[True]} passed, {counts[False]} failed")
sys.exit(1 if counts[False] else 0)
PY
