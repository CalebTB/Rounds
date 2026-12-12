---
description: Fresh-eyes check of a built screen against its board, its build notes and the build rules. Run after building a screen and before a sprint is called done.
argument-hint: [screen name or files]
context: fork
agent: reviewer
background: false
---

Review this against its sources: $ARGUMENTS

If nothing was named, review every screen this branch changed since it left `dev` (`git diff --name-only origin/dev...HEAD`).

Find each screen's board in `design/INDEX.md` and compare the code with the board, its state boards, its build notes, its motion boards and the sprint's plan (and the part it belongs to), as your instructions set out. A screen whose board has shipped (`docs/built-boards.json`, `shipped` set) is checked against its goldens instead: every golden the change updates must be listed under "Look changes" in the pull request, and one that isn't is a must-fix. A newly built screen must have its goldens (`docs/board-shots.md`). Run `python3 scripts/check_all.py` and `flutter analyze`.

Report must fix, should fix, and fine as is, with file and line and the source each must-fix breaks.
