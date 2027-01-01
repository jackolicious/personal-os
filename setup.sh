#!/bin/bash
# Personal OS setup. Creates a new folder for your vault and puts the installer in it.
#
#   bash setup.sh                asks where the vault should go
#   bash setup.sh PATH           no questions, PATH must be new or empty
#
# Nothing runs in the background after this. The interview asks about that later.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ok()   { echo "  [ok] $1"; }
warn() { echo "  [--] $1"; }
fail() { echo "  [!!] $1"; }

echo "Personal OS setup"
echo
ERRORS=0
command -v python3 >/dev/null 2>&1 && ok "Python 3" || { fail "Python 3 is missing. Get it from python.org"; ERRORS=1; }
command -v claude  >/dev/null 2>&1 && ok "Claude Code" || { fail "Claude Code is missing. Get it from claude.com/claude-code"; ERRORS=1; }
command -v markitdown >/dev/null 2>&1 && ok "markitdown" || warn "markitdown is missing. Only PDFs need it: pip install markitdown"
[ "$ERRORS" = 0 ] || { echo; fail "Install what is missing, then run this again."; exit 1; }

DEFAULT_VAULT="$HOME/personal-os"
if [ "$#" -gt 0 ]; then
  VAULT_PATH="$1"
else
  printf '\nWhere should your vault go? [%s]: ' "$DEFAULT_VAULT"
  read -r VAULT_PATH
  VAULT_PATH="${VAULT_PATH:-$DEFAULT_VAULT}"
fi
VAULT_PATH="${VAULT_PATH/#\~/$HOME}"

# Your notes must never land in a clone of this public repo.
mkdir -p "$(dirname "$VAULT_PATH")"
case "$(cd "$(dirname "$VAULT_PATH")" && pwd -P)/$(basename "$VAULT_PATH")/" in
  "$(cd "$SCRIPT_DIR" && pwd -P)"/*)
    fail "That is inside the installer's own folder, which is a public repository. Pick another place."; exit 1 ;;
esac

if [ -d "$VAULT_PATH" ] && [ -n "$(ls -A "$VAULT_PATH")" ]; then
  echo
  warn "$VAULT_PATH already has files in it."
  echo "       Your notes will not be touched, but a CLAUDE.md, GOALS.md or .gitignore there may be replaced."
  echo "       A new, empty folder is safer."
  [ "$#" -gt 0 ] && exit 1
  printf 'Continue anyway? [y/N]: '
  read -r CONFIRM
  [[ "$CONFIRM" =~ ^[Yy]$ ]] || exit 0
fi

mkdir -p "$VAULT_PATH/_bootstrap"
cp "$SCRIPT_DIR/personal-os-bootstrap.md" "$VAULT_PATH/"
cp "$SCRIPT_DIR/_bootstrap/"{README.md,context.md,archive.sh} "$VAULT_PATH/_bootstrap/"
cp -R "$SCRIPT_DIR/_bootstrap/phases" "$VAULT_PATH/_bootstrap/"
ok "Installer copied to $VAULT_PATH"

echo
echo "Next, run this. It starts with a short interview and takes about 20 minutes:"
echo
echo "  cd \"$VAULT_PATH\" && claude \"Read personal-os-bootstrap.md and follow it\""
