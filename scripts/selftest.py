#!/usr/bin/env python3
"""Prove each check fails when its rule is broken, and passes when it isn't.

Builds a throwaway copy of the setup in a temp folder, breaks one rule at a
time, and runs the real checks against it.

Usage: python3 scripts/selftest.py
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
COPY = ["CLAUDE.md", "README.md", ".claude", "docs", "scripts", "design/index.json", "design/README.md",
        "design/INDEX.md", "design/tokens.json", "design/system", ".github"]

GOOD_DART = """import 'package:flutter/material.dart';

class Greeting extends StatelessWidget {
  const Greeting({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    // Colors.red and width: 12 in a comment are fine.
    return Padding(
      padding: EdgeInsets.all(t.space4),
      child: Text(context.strings.hello, style: t.headline),
    );
  }
}
"""
BAD_DART = {
    "a colour": "final c = Color(0xFF2A1745);",
    "a named colour": "final c = Colors.red;",
    "a text style": "final s = TextStyle(fontSize: 17);",
    "padding as a number": "final p = EdgeInsets.all(16);",
    "a fixed width": "final b = SizedBox(width: 120);",
    "a size as a number": "final w = Container(height: 44);",
    "a radius": "final r = BorderRadius.circular(12);",
    "a duration": "final d = Duration(milliseconds: 450);",
    "a curve": "final c = Curves.easeOut;",
    "a dark check": "final dark = Theme.of(context).brightness == Brightness.dark;",
    "words in a widget": "final t = Text('Create event');",
    "the app name": "final n = 'Welcome to Rounds';",
}


def make_copy(tmp):
    for item in COPY:
        src = HERE / item
        if not src.exists():
            continue
        dst = tmp / item
        dst.parent.mkdir(parents=True, exist_ok=True)
        if src.is_dir():
            shutil.copytree(src, dst, ignore=shutil.ignore_patterns("__pycache__"))
        else:
            shutil.copy(src, dst)
    # the design index lists boards; give the copy empty stand-ins
    idx = json.loads((tmp / "design/index.json").read_text())
    for e in idx["screens"] + idx["motion"]:
        for key in ("file", "dark"):
            if e.get(key):
                p = tmp / e[key]
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text("<!-- stand-in -->")


def run(tmp, script, *args):
    env = dict(os.environ, ROUNDS_ROOT=str(tmp))
    r = subprocess.run([sys.executable, str(tmp / "scripts" / script), *args], cwd=tmp, env=env,
                       capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def hook(tmp, name, payload):
    env = dict(os.environ, CLAUDE_PROJECT_DIR=str(tmp))
    r = subprocess.run([sys.executable, str(tmp / ".claude/hooks" / name)], cwd=tmp, env=env,
                       input=json.dumps(payload), capture_output=True, text=True)
    return r.returncode, r.stderr


RESULTS = []


def expect(label, got, want):
    ok = got == want
    RESULTS.append(ok)
    print(("  ok    " if ok else "  FAIL  ") + label)


def main():
    tmp = Path(tempfile.mkdtemp(prefix="rounds-selftest-"))
    try:
        make_copy(tmp)
        lib = tmp / "lib/features/demo"
        lib.mkdir(parents=True)

        print("Clean copy")
        expect("name check passes", run(tmp, "check_names.py")[0], 0)
        code, out = run(tmp, "check_refs.py")
        expect("reference check passes" + ("" if code == 0 else "\n" + out), code, 0)
        (lib / "good.dart").write_text(GOOD_DART)
        expect("a clean Dart file passes", run(tmp, "check_dart.py", "lib/features/demo/good.dart")[0], 0)
        expect("the CI entry point passes on a clean copy", run(tmp, "check_all.py")[0], 0)

        print("Dart rules")
        for label, line in BAD_DART.items():
            (lib / "bad.dart").write_text(GOOD_DART + "\n" + line + "\n")
            expect(f"{label} is rejected", run(tmp, "check_dart.py", "lib/features/demo/bad.dart")[0], 1)
        # CI runs check_all.py, which checks every Dart file with --all.
        expect("the CI entry point rejects a bad Dart file anywhere", run(tmp, "check_all.py")[0], 1)
        max_lines = json.loads((tmp / "scripts/guard_config.json").read_text())["max_lines"]
        (lib / "good.dart").write_text("// x\n" * max_lines)
        expect("a file at the line limit passes", run(tmp, "check_dart.py", "lib/features/demo/good.dart")[0], 0)
        (lib / "bad.dart").write_text("// x\n" * (max_lines + 1))
        expect("a file over the line limit is rejected", run(tmp, "check_dart.py", "lib/features/demo/bad.dart")[0], 1)
        theme = tmp / "lib/core/theme"
        theme.mkdir(parents=True)
        (theme / "tokens.dart").write_text("const plum = Color(0xFF2A1745);\n")
        expect("the theme folder may hold values", run(tmp, "check_dart.py", "lib/core/theme/tokens.dart")[0], 0)
        (lib / "bad.dart").unlink()

        print("Hooks")
        (lib / "bad.dart").write_text("final c = Colors.red;\n")
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(lib / "bad.dart")}, "cwd": str(tmp)}
        expect("the after-edit hook rejects a bad Dart file", hook(tmp, "post_edit.py", payload)[0], 2)
        (lib / "bad.dart").unlink()
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(tmp / "design/tokens.json")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks design/", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Edit", "tool_input": {"file_path": str(tmp / "docs/plan/sprint-plan.md")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks the plan copies", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(tmp / ".env")}, "cwd": str(tmp)}
        expect("the before-edit hook blocks .env", hook(tmp, "pre_edit.py", payload)[0], 2)
        payload = {"tool_name": "Write", "tool_input": {"file_path": str(lib / "new.dart")}, "cwd": str(tmp)}
        expect("the before-edit hook allows ordinary files", hook(tmp, "pre_edit.py", payload)[0], 0)
        expect("the end-of-turn hook passes on a clean repo", hook(tmp, "stop_check.py", {"cwd": str(tmp)})[0], 0)

        print("Names")
        note = tmp / "docs/note.md"
        note.write_text("The Cahoots home screen.\n")
        expect("a retired name is rejected", run(tmp, "check_names.py")[0], 1)
        expect("the end-of-turn hook stops on it", hook(tmp, "stop_check.py", {"cwd": str(tmp)})[0], 2)
        expect("but only once per turn", hook(tmp, "stop_check.py", {"cwd": str(tmp), "stop_hook_active": True})[0], 0)
        note.write_text("Backgrounds and surrounds are not the app name.\n")
        expect("a name inside another word is left alone", run(tmp, "check_names.py")[0], 0)
        note.unlink()
        mig = tmp / "supabase/migrations"
        mig.mkdir(parents=True)
        (mig / "0001_x.sql").write_text("create table public.partys (id uuid primary key);\n")
        expect("a table that isn't in names.json is rejected", run(tmp, "check_names.py")[0], 1)
        (mig / "0001_x.sql").write_text("create table public.events (id uuid primary key);\n")
        expect("a table that is in names.json passes", run(tmp, "check_names.py")[0], 0)

        print("References")
        claude = tmp / "CLAUDE.md"
        text = claude.read_text()
        claude.write_text(text + "\nSee `docs/missing-file.md`.\n")
        expect("a path that doesn't exist is rejected", run(tmp, "check_refs.py")[0], 1)
        claude.write_text(text + "\nRun `/no-such-command`.\n")
        expect("a command that doesn't exist is rejected", run(tmp, "check_refs.py")[0], 1)
        claude.write_text(text)
        shutil.move(tmp / ".claude/agents/reviewer.md", tmp / "reviewer.md.bak")
        expect("a missing subagent is rejected", run(tmp, "check_refs.py")[0], 1)
        shutil.move(tmp / "reviewer.md.bak", tmp / ".claude/agents/reviewer.md")
        expect("and passes again once restored", run(tmp, "check_refs.py")[0], 0)

        print("Rename")
        (lib / "rounds_title.dart").write_text("class RoundsTitle {}\nconst roundsKey = 'rounds_key';\nconst bg = 'backgrounds';\n")
        (tmp / "lib/core/config").mkdir(parents=True)
        (tmp / "lib/core/config/app_config.dart").write_text("const appName = 'Rounds';\n")
        code, out = run(tmp, "rename.py", "apply", "Rounds", "Circles")
        moved = (lib / "circles_title.dart")
        body = moved.read_text() if moved.exists() else ""
        expect("the rename changes identifiers in all three casings",
               "class CirclesTitle" in body and "circlesKey" in body and "circles_key" in body, True)
        expect("the rename leaves other words alone", "backgrounds" in body, True)
        expect("the rename moves files", moved.exists(), True)
        expect("the rename updates the app config", "Circles" in (tmp / "lib/core/config/app_config.dart").read_text(), True)
        reg = json.loads((tmp / "docs/names.json").read_text())
        expect("the rename updates names.json and retires the old name",
               reg["app"]["name"] == "Circles" and any(r["name"] == "Rounds" for r in reg["retired"]), True)
        expect("the rename leaves the design and the plan copies alone",
               "Rounds" in (tmp / "docs/plan/sprint-plan.md").read_text(), True)
        code, out = run(tmp, "check_names.py")
        expect("and the name check then lists what is left to change by hand", code == 1 and "retired name" in out, True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    failed = RESULTS.count(False)
    print(f"\n{len(RESULTS) - failed} of {len(RESULTS)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
