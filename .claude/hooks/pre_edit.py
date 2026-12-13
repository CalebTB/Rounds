#!/usr/bin/env python3
"""PreToolUse hook for Edit and Write: refuse edits to files that must not be edited by hand."""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

READ_ONLY = {
    "design/": "design/ is read-only. A design change is made on the design canvas first, then copied here.",
    "docs/plan/": "docs/plan/ holds copies of the planning docs. Put the decision in the sprint note and ask for the source doc to be updated.",
    "docs/spec/": "docs/spec/ holds a copy of the spec. Put the decision in the sprint note and ask for the source doc to be updated.",
}

# A sprint's plan (sprint-18-plan.md) or a named piece's (chat-1-plan.md).
PLAN = re.compile(r"docs/sprints/(?:sprint-[\d.]+|[a-z]+-\d+)-plan\.md")


def main():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    file_path = (data.get("tool_input") or {}).get("file_path")
    if not file_path:
        return 0
    root = Path(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or ".").resolve()
    try:
        rel = Path(file_path).resolve().relative_to(root).as_posix()
    except ValueError:
        return 0
    for prefix, why in READ_ONLY.items():
        if rel.startswith(prefix):
            print(f"Blocked: {rel}. {why}", file=sys.stderr)
            return 2
    name = rel.rsplit("/", 1)[-1]
    if name == ".env" or name.startswith(".env."):
        print(f"Blocked: {rel} holds secrets. Ask Caleb to change it.", file=sys.stderr)
        return 2
    if rel.startswith("supabase/migrations/") and tracked(root, rel):
        print(f"Blocked: {rel} is a committed migration. Write a new migration instead of editing it.",
              file=sys.stderr)
        return 2
    if PLAN.fullmatch(rel) and tracked(root, rel):
        print(f"Blocked: {rel} is a plan Caleb approved. Put a change in the part note as a decision, "
              "and take a change to what it builds back to Caleb.", file=sys.stderr)
        return 2
    return 0


def tracked(root, rel):
    """True when the file exists and git already has it."""
    return (root / rel).exists() and subprocess.run(["git", "ls-files", "--error-unmatch", rel], cwd=root,
                                                    capture_output=True).returncode == 0


if __name__ == "__main__":
    sys.exit(main())
