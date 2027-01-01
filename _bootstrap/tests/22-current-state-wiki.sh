#!/usr/bin/env bash
# Verify that no instruction still tells a workflow to pile dated sections onto a wiki page.
# One leftover "append" line is enough to bring the pile back, because each workflow reads only
# its own file. A page that only grows stops saying what is true, and nothing contradicts it.
set -euo pipefail
PASS=0; FAIL=0
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
ok()  { echo "PASS: $1"; PASS=$((PASS+1)); }
bad() { echo "FAIL: $1"; FAIL=$((FAIL+1)); }

echo "=== 22-current-state-wiki ==="
OLD='append(ing)? (a )?(new )?dated section|synthesis (is )?append-only|Append-only, never rewritten|Append "Synthesis as of|Never rewrite existing sections|first dated section'
for f in README.md CONTRIBUTING.md _bootstrap/context.md _bootstrap/phases/*.md; do
  hits="$(grep -niE "$OLD" "$f" || true)"
  if [ -z "$hits" ]; then ok "$f has no append-only wiki rule"; else bad "$f still says: $hits"; fi
done

section() { awk -v h="### \`$2\`" '/^### `/{on=(index($0,h)==1)} on' "_bootstrap/phases/$1"; }
has() { if printf '%s\n' "$1" | grep -F -- "$2" >/dev/null; then ok "$3"; else bad "$3"; fi; }
TEMPLATE="$(section 05-templates.md _system/templates/wiki-page.md)"
NIGHTLY="$(section 06-workflows.md _system/workflows/nightly-synthesis.md)"
REMEMBER="$(section 06-workflows.md _system/workflows/wiki-remember.md)"
LINT="$(section 06-workflows.md _system/workflows/wiki-lint.md)"
has "$TEMPLATE" "## What is true now" "the template leads with what is true now"
has "$TEMPLATE" "## History"          "the template keeps old statements"
for w in "$NIGHTLY" "$REMEMBER"; do has "$w" "by the rule in \`Knowledge/CLAUDE.md\`" "the workflow points at the one update rule"; done
has "$NIGHTLY" "Touch only the pages tonight's sources name" "nightly stays incremental"
has "$LINT" "Claims gone stale" "the monthly lint checks claims against their sources"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
