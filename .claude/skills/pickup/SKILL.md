---
description: Pick up where the last chat left off. Reads the hand-off, checks it against the repo, and says what to do next.
---

Find out where the work stands and report. Change nothing.

1. Read `docs/HANDOFF.md` and the newest note in `docs/sprints/`.
2. Compare them with the repo: `git status`, `git log -15 --oneline`, the migrations present, the screens present.
3. Run `python3 scripts/check_all.py` and report what it says.
4. Report: the current sprint, what is built, what the hand-off says is next, and anything where the hand-off and the repo disagree.
5. Propose the next step and wait.
