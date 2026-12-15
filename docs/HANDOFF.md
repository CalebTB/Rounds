# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint. It stays short: where things stand and what is next.

## Where things stand

- **Chat pieces 1 and 2 are built and merged into `dev`.** Piece 1 · Reactions and replies (PR 85, Dec 13; note `docs/sprints/chat-1.md`). Piece 2 · Crew chat, headcount and polls (PR 93, Dec 14; note `docs/sprints/chat-2.md`, phone steps `docs/sprints/chat-2-phone-steps.md`). Chat ships as one feature in pieces, not numbered sprints (Caleb, Dec 12): each piece runs `/sprint chat-<k> <part>` from its plan in `docs/sprints/`. Caleb tested both on two simulators; pushes and a phone still on 1.5 wait for real phones on staging. They ship with the next release, 1.6.0, which also turns on crew pushes (`crew_pushes_min_app_version`).
- **Next, in Caleb's order (Dec 14):** Money in the event (`money-1`, plan approved Dec 14), then Chat piece 4 and Nudges (`nudges-1`, approved) side by side, then Chat pieces 5 and 6, then Sprint 18, then `money-2`. The approved plans are in the project's files (`sprints/money/`, `sprints/nudges/`); each one's first part commits it to `docs/sprints/` unchanged.
- **Sprint 18 · The website** waits until Chat is working all the way through (Caleb, Dec 13). Its plan is approved; Part A is PR 90, held unmerged. Before it merges, its two migrations (`20261213072106`, `20261213074800`) take timestamps after Chat's last migration, its `rate_counts_kind_known` keeps every Chat kind, and the definer list in `supabase/tests/crew_access_test.sql` is merged.
- **Sprint 17 · One-off events and guests** is in `dev` (PR 66, Dec 13), with Delete group and PR 81's fixes. Note `docs/sprints/sprint-17.md`. It ships with the next release.
- **Sprint 17.6 · roundsapp.net for the stores** is live (note `docs/sprints/sprint-17.6.md`); its live checks and badge files wait on Caleb.
- **Sprint 17.5 · Android:** 1.5.1 is on Google Play's closed test (12 testers for 14 days before production). Part B (an Android build in CI) is merged; the close needs the emulator.
- **Releases:** 1.5.0 (iOS) and 1.5.1 (first Play build). `main` also holds unreleased 16.7 and the `/sprint` rework, so the Release check fails on web-only pull requests into `main` until the next release raises the version. Never press "Update branch" on a bring-back pull request.
- **Testing** (Caleb, Dec 13): the full suites run on GitHub; a thread runs only the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally, and still makes goldens locally (`docs/board-shots.md`).
- **Waiting on Caleb's phone steps:** Sprints 6 to 16.7, 17, 17.6 and Chat pieces 1 and 2. Marking each done, and its tag, is Caleb's.
- **Environments** (`docs/RELEASES.md`): staging `staging-dev` follows `dev`; live changes only with a release merged into `main`. Never `supabase db push` to either. Tags come from GitHub workflows only.
- **Last note:** `docs/sprints/chat-2.md`. The one before is `docs/sprints/chat-1.md`.

## Next three tasks

1. **Money in the event, `money-1`** (approved Dec 14): build it on `money-1/event-costs`, from its plan, now that PR 93 is in `dev`.
2. **Chat pieces 1 and 2 on real phones** (Caleb): `docs/sprints/chat-1-phone-steps.md` and `docs/sprints/chat-2-phone-steps.md` against staging, including the pushes and a phone still on 1.5. Then a 1.6.0 release can carry them.
3. **Chat piece 4 and Nudges, side by side** after `money-1`: Chat piece 4's plan is still to write; `nudges-1` is approved.

## The rest of the hand-off

- `docs/handoff/open-questions.md`: questions earlier sprints left for Caleb.
- `docs/handoff/decisions.md`: decisions a later sprint must know that aren't in the plan yet.
- `docs/handoff/for-source-docs.md`: what to carry back to the claude.ai docs.
