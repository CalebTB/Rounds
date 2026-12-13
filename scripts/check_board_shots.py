#!/usr/bin/env python3
"""Check the built boards, their goldens and their shot list agree.

docs/built-boards.json lists every board the app has built and has goldens
for (docs/board-shots.md). For each one this checks:

- its light board, and its dark one if it has one, are in design/screens/;
- its goldens are in test/goldens/light/ and test/goldens/dark/;
- the shot list in test/board_shots/ opens it;
- "shipped" is empty or a release with notes in docs/releases/;
- "canvas", the feature canvas its screenshot is on, is set only once it
  shipped: a board becomes a screenshot only when it is in a store release.

And the other way: every golden and every board the shot list opens is in
docs/built-boards.json.

Usage: python3 scripts/check_board_shots.py
"""
import json
import re
import sys

from _common import ROOT

LIST = "docs/built-boards.json"
SHOTS = ROOT / "test" / "board_shots"
GOLDENS = ROOT / "test" / "goldens"
RELEASE = re.compile(r"^v\d+\.\d+\.\d+$")
SHOT_NAME = re.compile(r"\b(?:board|dark):\s*'([A-Za-z0-9]+)'")


def shot_list_names():
    """The boards the shot list opens, light and dark."""
    if not SHOTS.exists():
        return set()
    names = set()
    for path in SHOTS.glob("*.dart"):
        names.update(SHOT_NAME.findall(path.read_text(encoding="utf-8")))
    return names


def golden_names(theme):
    folder = GOLDENS / theme
    return {p.stem for p in folder.glob("*.png")} if folder.exists() else set()


def problems_in(entries):
    problems = []
    listed = {"light": set(), "dark": set()}
    shot = shot_list_names()
    for e in entries:
        board, dark = e.get("board"), e.get("dark")
        name = board or "an entry"
        if not board:
            problems.append(f"{LIST}: an entry has no board.")
            continue
        for theme, file in (("light", board), ("dark", dark)):
            if not file:
                continue
            listed[theme].add(file)
            if not (ROOT / f"design/screens/{theme}/{file}.dc.html").exists():
                problems.append(f"{LIST}: {file} isn't a board in design/screens/{theme}/.")
            if not (GOLDENS / theme / f"{file}.png").exists():
                problems.append(f"{name}: no golden at test/goldens/{theme}/{file}.png. Run "
                                "flutter test --update-goldens test/board_shots/board_shots_test.dart")
            if file not in shot:
                problems.append(f"{name}: the shot list in test/board_shots/ doesn't open {file}.")
        shipped, canvas = e.get("shipped"), e.get("canvas")
        if shipped is not None:
            if not RELEASE.match(str(shipped)):
                problems.append(f"{name}: shipped is {shipped!r}, not a release like v1.5.0.")
            elif not (ROOT / f"docs/releases/{shipped}.md").exists():
                problems.append(f"{name}: shipped names {shipped}, which has no docs/releases/{shipped}.md.")
        if canvas and shipped is None:
            problems.append(f"{name}: its screenshot is on {canvas}, but it hasn't shipped. "
                            "A board becomes a screenshot only once it is in a store release.")
    for theme in ("light", "dark"):
        for extra in sorted(golden_names(theme) - listed[theme]):
            problems.append(f"test/goldens/{theme}/{extra}.png: a golden for a board {LIST} doesn't list.")
    for extra in sorted(shot - listed["light"] - listed["dark"]):
        problems.append(f"test/board_shots/: opens {extra}, which {LIST} doesn't list.")
    return problems


def main():
    path = ROOT / LIST
    if not path.exists():
        print(f"check_board_shots: {LIST} is missing.")
        return 1
    try:
        entries = json.loads(path.read_text(encoding="utf-8"))["boards"]
    except (ValueError, KeyError) as e:
        print(f"check_board_shots: {LIST} can't be read: {e}")
        return 1
    problems = problems_in(entries)
    for p in problems:
        print(f"check_board_shots: {p}")
    if not problems:
        print(f"check_board_shots: {len(entries)} built board(s) clean")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
