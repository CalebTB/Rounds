---
description: Build one part of an approved sprint plan, or close the sprint once every part is merged. The plan is written and approved before this runs.
argument-hint: [sprint number] [part letter | close]
disable-model-invocation: true
---

Run `/sprint $ARGUMENTS`.

The first word is the sprint number, the second the part (`A`, `B`, ...) or `close`. With no part, the plan's only part is built, and a plan with several parts asks which one first.

Since Sprint 18 a sprint is planned before it is built (Caleb, Dec 9, 2026). The coordinator writes the plan from `docs/sprints/PLAN-TEMPLATE.md`, Caleb approves it, and each part goes to its own thread. This command builds from that plan. It doesn't plan the sprint again, and it doesn't ask for a yes the plan already has.

## Building a part

1. **Find the plan.** It is `docs/sprints/sprint-<n>-plan.md`, or the path or text the thread was handed. Stop and say so if:
   - there is no plan: the coordinator writes it first, and this command doesn't write one;
   - it has no "Approved by Caleb on" line: it waits on Caleb's yes;
   - the part isn't in it.
2. **Read.** The plan's "The sprint", "Decided" and this part's section; `docs/HANDOFF.md`; the last sprint note in `docs/sprints/`; and the notes of any part already merged (`docs/sprints/sprint-<n>-part-<x>.md`). Nothing else should be needed to start. If something is, say what.
3. **Check it can start.** Every part in "Starts after" is merged into `dev` (`git fetch origin dev`, then look). If one isn't, stop and say which, and what it waits for.
4. **Check the plan against the repo.** The boards it names are in `design/INDEX.md`, a table it adds isn't there already, the names it gives are free in `docs/names.json`, and the files it owns aren't ones another open part owns. A difference that changes what gets built is Caleb's: ask once, in one message, and build what it doesn't touch meanwhile. A difference that doesn't goes in the part note as a decision.
5. **Say what you're building** in a line or two: the part, its Builds lines and its branch. Then start. The plan's approval is the yes.
6. **Branch.** Cut the plan's branch for the part (`sprint-<n>/<topic>`) from `dev`. A session told to use another branch uses that one and says so in the pull request. If the plan isn't in the repo yet, commit it to `docs/sprints/sprint-<n>-plan.md` unchanged as the branch's first commit.
7. **Schema, if the part has it.** Use the `schema-architect` subagent: one migration with the part's tables, their row-level security and the access tests, and the names in `docs/names.json`. Then run `/rls-audit`.
8. **Screens.** For each screen the part lists, run `/screen` with its board from `design/INDEX.md`. Build shared components before the screens that use them, and only the ones this part owns.
9. **Tests.** Use the `test-writer` subagent to turn this part's "Done when" lines into tests, and into phone steps where a test can't reach. Each screen the part builds gets its goldens, light and dark, as `/screen` says (`docs/board-shots.md`).
10. **Review.** Run `/design-check` on every screen built. Fix each must-fix, then check again.
11. **Checks.** `python3 scripts/check_all.py`, `flutter analyze`, `flutter test`, and the database tests if the part has a migration. All clean.
12. **Part note.** Copy `docs/sprints/PART-TEMPLATE.md` to `docs/sprints/sprint-<n>-part-<x>.md` and fill every section from what was done. Don't rewrite `docs/HANDOFF.md` or write `docs/sprints/sprint-<n>.md`: the close does, so parallel parts don't collide.
13. **Pull request.** Push the branch and open a pull request into `dev` (`--base dev`) titled "Sprint <n> · Part <X> · <name>". Its body links the plan's part and the part note, lists the decisions, says what the part gives the parts after it, and lists under "Look changes" every golden in `test/goldens/` it adds or changes. Caleb merges it.

If the plan has only one part, the same thread closes the sprint once the part is built: steps 2 to 5 of the close run on the part's branch, and the note and hand-off go in the same pull request.

## Closing the sprint

1. **Check every part is merged** into `dev`. If one isn't, stop and say which.
2. **Branch.** Cut `sprint-<n>/close` from `dev`, or the branch the session is told to use.
3. **Check everything together.** On `dev` with every part in it: `python3 scripts/check_all.py`, `flutter analyze`, the full `flutter test`, and the database tests. If the sprint has a migration, run `/rls-audit`. Then a `reviewer` subagent pass over the whole sprint against the plan: is anything from "Not yet" built, any Builds line missing, any screen two parts both changed, any screen built without its goldens in `test/goldens/` and its entry in `docs/built-boards.json`? Fix each must-fix on this branch.
4. **Phone steps.** Gather the parts' phone steps, and any line that needed several parts together, into `docs/sprints/sprint-<n>-phone-steps.md`.
5. **Hand off.** Run `/handoff`. It folds the part notes into `docs/sprints/sprint-<n>.md` and rewrites `docs/HANDOFF.md`.
6. **Pull request** into `dev` (`--base dev`), titled "Sprint <n> · Close".

## Rules for the whole sprint

- Build only what the plan lists, and only what this part takes. Leave out everything on its "Not yet" line, even when a board shows it.
- What the plan's "Decided" section settles is settled. Don't ask it again.
- A decision the plan doesn't cover is Caleb's. Ask, take the default the plan points to if there is one while waiting, and record it in the part note.
- Never edit the plan once it is committed. A change to it goes in the part note, and a change to what the sprint builds goes back to Caleb.
- Never mark the sprint done. Caleb does that after running the "Done when" list on real phones.
