#!/usr/bin/env python3
"""PostToolUse hook for Edit and Write: run the Dart guard check on the file just written."""
import json
import os
import sys
from pathlib import Path


def main():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    file_path = (data.get("tool_input") or {}).get("file_path") or ""
    if not file_path.endswith(".dart"):
        return 0
    root = Path(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or ".").resolve()
    os.environ["ROUNDS_ROOT"] = str(root)
    sys.path.insert(0, str(root / "scripts"))
    try:
        import check_dart
        rel = Path(file_path).resolve().relative_to(root).as_posix()
    except (ImportError, ValueError):
        return 0
    problems = check_dart.check_file(rel)
    if problems:
        print("This file breaks the build rules. Fix it now:\n" + "\n".join(problems), file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
