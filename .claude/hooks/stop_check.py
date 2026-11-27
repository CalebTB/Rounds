#!/usr/bin/env python3
"""Stop hook: don't end a turn with a stale name or a broken reference."""
import json
import os
import sys
from pathlib import Path


def main():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        data = {}
    if data.get("stop_hook_active"):
        return 0  # already asked once this turn; don't loop
    root = Path(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or ".").resolve()
    os.environ["ROUNDS_ROOT"] = str(root)
    sys.path.insert(0, str(root / "scripts"))
    try:
        import check_names
        import check_refs
    except ImportError:
        return 0
    problems = check_names.check() + check_refs.check()
    if problems:
        print("Before finishing, fix these, or tell Caleb why they can't be fixed now:\n" + "\n".join(problems[:40]),
              file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
