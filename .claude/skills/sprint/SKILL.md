---
description: Build one part of an approved sprint plan or feature piece plan, or close it once every part is merged. The plan is written and approved before this runs.
argument-hint: [sprint number | piece name] [part letter | close]
disable-model-invocation: true
---

Run `/sprint $ARGUMENTS`.

The first word names the plan: a sprint's number (`18`, `15.5`) or a feature piece's name (`chat-1`). The second is the part (`A`, `B`, ...) or `close`. With no part, the plan's only part is built, and a plan with several parts asks which one first.

**The plan's id** starts every path and branch below. A sprint's id is `sprint-<n>` (`sprint-18`). A piece's id is its name (`chat-1`).

- Plan: `docs/sprints/<id>-plan.md`, so `sprint-18-plan.md` or `chat-1-plan.md`.
- Part note: `docs/sprints/<id>-part-<x>.md`.
- Closing note: `docs/sprints/<id>.md`. Phone steps: `docs/sprints/<id>-phone-steps.md`.
- Branch: `<id>/<topic>`, so `sprint-18/schema` or `chat-1/schema`.

A piece is part of a feature that ships in pieces instead of numbered sprints: Chat, from Dec 12, 2026. Its name is the feature and the piece's number. It runs exactly like a sprint, with two differences. It has no `sprint-<n>` tag; it is done once Caleb has checked it on phones, and it ships in the next release. And its titles read "Chat piece 1" where a sprint's read "Sprint 18".

Since Sprint 18 a sprint is planned before it is built (Caleb, Dec 9, 2026). The coordinator writes the plan from `docs/sprints/PLAN-TEMPLATE.md`, Caleb approves it, and each part goes to its own thread. This command builds from that plan. It doesn't plan the sprint again, and it doesn't ask for a yes the plan already has.

## Building a part

1. **Find the plan.** It is `docs/sprints/<id>-plan.md`, or the path or text the thread was handed. Stop and say so if:
   - there is no plan: the coordinator writes it first, and this command doesn't write one;
   - it has no "Approved by Caleb on" line: it waits on Caleb's yes;
   - the part isn't in it.
2. **Read.** The plan's "The sprint", "Decided" and this part's section; `docs/HANDOFF.md`; the last sprint note in `docs/sprints/`; and the notes of any part already merged (`docs/sprints/<id>-part-<x>.md`). Nothing else should be needed to start. If something is, say what.
3. **Check it can start.** Every part in "Starts after" is merged into `dev` (`git fetch origin dev`, then look). If one isn't, stop and say which, and what it waits for.
4. **Check the plan against the repo.** The boards it names are in `design/INDEX.md`, a table it adds isn't there already, the names it gives are free in `docs/names.json`, the stops its "Tour:" line names are in `lib/features/tour/tour_stops.dart` (or free to add), and the files it owns aren't ones another open part owns. A difference that changes what gets built is Caleb's: ask once, in one message, and build what it doesn't touch meanwhile. A difference that doesn't goes in the part note as a decision.
5. **Say what you're building** in a line or two: the part, its Builds lines and its branch. Then start. The plan's approval is the yes.
6. **Branch.** Cut the plan's branch for the part (`<id>/<topic>`) from `dev`. A session told to use another branch uses that one and says so in the pull request. If the plan isn't in the repo yet, commit it to `docs/sprints/<id>-plan.md` unchanged as the branch's first commit.
7. **Schema, if the part has it.** Use the `schema-architect` subagent: one migration with the part's tables, their row-level security and the access tests, and the names in `docs/names.json`. Then run `/rls-audit`.
8. **Screens.** For each screen the part lists, run `/screen` with its board from `design/INDEX.md`. Build shared components before the screens that use them, and only the ones this part owns.
9. **Tour.** Read the plan's "Tour:" line. For each stop it gives this part, add, move or remove the three together: the entry in `lib/features/tour/tour_stops.dart`, its title and line in the strings file, and the one `TourAnchor` round its control. If this part moves, renames or removes a control that is wrapped in a `TourAnchor` and the plan doesn't say, move the wrapper with the control and record it in the part note. A plan with no "Tour:" line (one written before tour-1) counts as "no change". `python3 scripts/check_tour.py` must pass.
10. **Tests.** Use the `test-writer` subagent to turn this part's "Done when" lines into tests, and into phone steps where a test can't reach. Each screen the part builds gets its goldens, light and dark, as `/screen` says (`docs/board-shots.md`).
11. **Review.** Run `/design-check` on every screen built. Fix each must-fix, then check again.
12. **Checks.** `python3 scripts/check_all.py`, `flutter analyze`, `flutter test`, and the database tests if the part has a migration. All clean.
13. **Part note.** Copy `docs/sprints/PART-TEMPLATE.md` to `docs/sprints/<id>-part-<x>.md` and fill every section from what was done. Don't rewrite `docs/HANDOFF.md` or write `docs/sprints/<id>.md`: the close does, so parallel parts don't collide.
14. **Pull request.** Push the branch and open a pull request into `dev` (`--base dev`) titled "Sprint <n> · Part <X> · <name>" (a piece: "Chat piece 1 · Part <X> · <name>"). Its body links the plan's part and the part note, lists the decisions, says what the part gives the parts after it, and lists under "Look changes" every golden in `test/goldens/` it adds or changes. Caleb merges it.

If the plan has only one part, the same thread closes the sprint once the part is built: steps 2 to 5 of the close run on the part's branch, and the note and hand-off go in the same pull request.

## Closing the sprint

1. **Check every part is merged** into `dev`. If one isn't, stop and say which.
2. **Branch.** Cut `<id>/close` from `dev`, or the branch the session is told to use.
3. **Check everything together.** On `dev` with every part in it: `python3 scripts/check_all.py`, `flutter analyze`, the full `flutter test`, and the database tests. If the sprint has a migration, run `/rls-audit`. Then a `reviewer` subagent pass over the whole sprint against the plan: is anything from "Not yet" built, any Builds line missing, any screen two parts both changed, any screen built without its goldens in `test/goldens/` and its entry in `docs/built-boards.json`, and the tour question: did the sprint move, rename or remove anything a stop points at, or ship a control that would beat a stop in `docs/tour-pick.md`? Fix each must-fix on this branch.
4. **Phone steps.** Gather the parts' phone steps, and any line that needed several parts together, into `docs/sprints/<id>-phone-steps.md`.
5. **Hand off.** Run `/handoff`. It folds the part notes into `docs/sprints/<id>.md` and rewrites `docs/HANDOFF.md`.
6. **Pull request** into `dev` (`--base dev`), titled "Sprint <n> · Close" (a piece: "Chat piece 1 · Close").

## Rules for the whole sprint

- Build only what the plan lists, and only what this part takes. Leave out everything on its "Not yet" line, even when a board shows it.
- What the plan's "Decided" section settles is settled. Don't ask it again.
- A decision the plan doesn't cover is Caleb's. Ask, take the default the plan points to if there is one while waiting, and record it in the part note.
- Never edit the plan once it is committed. A change to it goes in the part note, and a change to what the sprint builds goes back to Caleb.
- Never mark the sprint or piece done. Caleb does that after running the "Done when" list on real phones.
