---
description: Build one Rounds screen from its board file, with its states and motion. Use for any single screen or shared component.
argument-hint: [screen name or board file]
---

Build the screen: $ARGUMENTS

1. Find it in `design/INDEX.md`. Read its board, every state board listed beside it, its build notes in `docs/plan/screen-build-notes.md` (or `docs/plan/v2-screen-build-notes.md` for a v2 screen, Sprint 16 on), and its motion boards. Read `design/README.md` if you haven't this session.
2. Check the sprint's plan (`docs/sprints/sprint-<n>-plan.md`, or its entry in `docs/plan/sprint-plan.md` for a sprint without one): what of this screen is built now, by which part, and what is on the "Not yet" line.
3. List the shared components the board uses. Build or extend any that are missing first, from their folder in `design/system/components/`.
4. Use the `flutter-builder` subagent to build it:
   - theme tokens only, no values written in widgets
   - shared components before new ones
   - the states: first-time empty, loading, couldn't load, offline, long content
   - the phone's own pickers, share sheet, permission prompts and keyboard
   - motion from the curve and duration tokens, with the Reduce Motion crossfade
   - no fixed widths or heights; holds at 320 and 430 wide and at the largest text size
5. Wire it to real data through the feature's repository, and add it to the router.
6. Run `python3 scripts/check_all.py` and `flutter analyze`.
7. Run `/design-check` on it and fix each must-fix.

Say what you built from which board, and anything on the board you left out and why.
