#!/usr/bin/env bash
# Verify wiki-remember sends a correction to the file that caused it. A correction filed only as a
# wiki note leaves the faulty workflow in place, so the next run repeats the mistake.
# Checks read the wiki-remember section alone, so text elsewhere in the phase cannot satisfy them.
set -euo pipefail
PASS=0; FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SECTION="$(mktemp)"; trap 'rm -f "$SECTION"' EXIT
awk '/^### `_system\/workflows\//{on=0} /^### `_system\/workflows\/wiki-remember.md`/{on=1} on' \
  "$ROOT/_bootstrap/phases/06-workflows.md" > "$SECTION"

line() { grep -n -F -- "$1" "$SECTION" | head -1 | cut -d: -f1 || true; }
has() { if [ -n "$(line "$1")" ]; then echo "PASS: $2"; PASS=$((PASS+1)); else echo "FAIL: $2"; FAIL=$((FAIL+1)); fi; }
before() {
  local a b; a="$(line "$1")"; b="$(line "$2")"
  if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then echo "PASS: $3"; PASS=$((PASS+1))
  else echo "FAIL: $3"; FAIL=$((FAIL+1)); fi
}

echo "=== 20-fix-at-the-cause ==="
has "- Corrections:" "the session review looks for corrections"
before "A setting, hook or check" "An edit to the workflow" "mechanisms come before edited instructions"
before "An edit to the workflow" "A wiki note, when neither fits" "a wiki note is the last resort"
before "Fix: [path" "Wait for user confirmation" "fixes are proposed before the approval step"
before "Wait for user confirmation" "For a fix: make the edit" "fixes are made only after approval"
has "show that it works" "a fix has to be shown working"
has '`BACKLOG.md` as `- [DATE] fix:' "a fix that has to wait goes to the backlog"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
