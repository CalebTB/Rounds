---
description: Run one sprint of the Rounds plan from start to finish, with its screens built in the same sprint.
argument-hint: [sprint number]
disable-model-invocation: true
---

Run Sprint $ARGUMENTS. If no number is given, take the current sprint from `docs/HANDOFF.md`.

1. **Read.** `docs/HANDOFF.md`, the last note in `docs/sprints/`, and this sprint's entry in `docs/plan/sprint-plan.md`. Nothing else should be needed to start. If something is, say what.
2. **Restate.** Tell Caleb in a few lines: what this sprint builds, its tables, its motions, its "Not yet" list, and its "Done when" list. Wait for a yes.
3. **Schema first.** Use the `schema-architect` subagent: one migration with the sprint's tables, their row-level security, and the access tests. Then run `/rls-audit`.
4. **Screens.** For each screen the sprint lists, run `/screen` with its board from `design/INDEX.md`. Build shared components before the screens that use them.
5. **Tests.** Use the `test-writer` subagent to turn the "Done when" list into tests and phone steps.
6. **Review.** Run `/design-check` on every screen built. Fix each must-fix, then check again.
7. **Checks.** `python3 scripts/check_all.py`, `flutter analyze`, `flutter test`, and the database tests. All clean.
8. **Hand off.** Run `/handoff`.

Rules for the whole sprint:
- Build only what the entry lists. Leave out everything on its "Not yet" line, even when a board shows it.
- A decision the plan doesn't cover is Caleb's. Ask, then record it in the sprint note.
- Never mark the sprint done. Caleb does that after running the "Done when" list on real phones.
