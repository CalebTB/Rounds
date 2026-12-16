---
description: Pick up where the last chat left off. Reads the hand-off, checks it against the repo, and says what to do next.
---

Find out where the work stands and report. Change nothing.

1. Read `docs/HANDOFF.md`, `docs/handoff/open-questions.md`, the newest note in `docs/sprints/`, and the current sprint's or piece's plan (`docs/sprints/sprint-<n>-plan.md`, or a piece's such as `chat-1-plan.md`) if it has one.
2. Compare them with the repo: `git status`, `git log -15 --oneline`, the migrations present, the screens present.
3. Run `python3 scripts/check_all.py` and report what it says.
4. Report: the current sprint, what is built, what the hand-off says is next, and anything where the hand-off and the repo disagree. For a sprint in parts, say which parts are merged, which have an open pull request, which can start, and whether it is ready for `/sprint <n> close` (`/sprint chat-1 close` for a piece).
5. Propose the next step and wait.
