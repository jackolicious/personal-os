#!/usr/bin/env python3
"""Write every file the phases define into a vault.  Usage: write-files.py VAULT

A phase marks a file with a line that starts with its path in backticks, as `### ` heading or in
bold, and the fenced block after it is the content. This copies those blocks exactly, so no model
has to retype them. Files that already exist are kept. Claude fills in the personal parts later.
"""
import datetime as dt
import re
import sys
from pathlib import Path

MARK = re.compile(r"^(?:### |\*\*)`([^`\s]*[\w])`")
FENCE = re.compile(r"^(`{3,})\w*\s*$")
SKIP = {"profile/preferences/calendar.md"}      # only for people who connect a calendar


def blocks(text):
    """Yield (path or None, content) for each fenced block. The path is the last mark before it."""
    path = fence = None
    for line in text.splitlines():
        if fence:
            if line.rstrip() == fence:
                yield path, "\n".join(body) + "\n"
                path = fence = None
            else:
                body.append(line)
        elif m := FENCE.match(line):
            fence, body = m.group(1), []
        elif m := MARK.match(line):
            path = m.group(1)
    if fence:
        sys.exit(f"unclosed block for {path}")


def files(phases):
    found = {}
    for phase in sorted(phases.glob("0[1-8]-*.md")):
        for path, content in blocks(phase.read_text(encoding="utf-8")):
            if path and "[" not in path and path not in SKIP:
                if path in found:
                    sys.exit(f"{path} is defined twice")
                found[path] = content
    return found


def main():
    vault, phases = Path(sys.argv[1]), Path(__file__).resolve().parent / "phases"
    _, folders = next(blocks((phases / "01-scaffold.md").read_text(encoding="utf-8")))
    for folder in folders.split():
        (vault / folder).mkdir(parents=True, exist_ok=True)
    kept, written = [], 0
    for path, content in files(phases).items():
        target = vault / path
        if target.exists():
            kept.append(path)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content.replace("Last Updated: [DATE]", f"Last Updated: {dt.date.today()}"), encoding="utf-8")
        if content.startswith("#!"):
            target.chmod(0o755)
        written += 1
    print(f"{written} files written")
    if kept:
        print("kept your existing: " + ", ".join(kept))


if __name__ == "__main__":
    main()
