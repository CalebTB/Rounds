# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint. It stays short: where things stand and what is next.

## Where things stand

- **Tour piece 1 · A first look around is built and merged into `dev`** (PR 120, Dec 18; note `docs/sprints/tour-1.md`, phone steps `docs/sprints/tour-1-phone-steps.md`, the pick `docs/tour-pick.md`). Someone who has just started or joined their first group gets the offer once, a beat after "You're in" has gone; Show me walks up to nine stops, each ringing one real control with a tip; Settings has Take the tour under What's new. The offer joins the after-Home gate ahead of What's new through its new after-setup door. One list (`lib/features/tour/tour_stops.dart`), at most nine stops, held by `scripts/check_tour.py`; every plan has a "Tour:" line and release prep runs the pick again (build rule 13). Caleb began walking it on an iPhone simulator on Dec 18; a follow-up fix gathers his notes (first: the offer comes a little late after "You're in"). Aimed at 1.6.0.
- **Chat is built all the way through: pieces 1 to 6 are merged into `dev`** (PRs 85, 93, 100, 101, 102, 107; notes `chat-1.md`, `chat-2.md`, `chat-4.md` to `chat-6.md`). Event chats stay about their event (Caleb, Dec 15). Caleb tried every piece on two simulators; pushes, two real phones and a phone on 1.5 wait for real phones on staging. 1.6.0 also turns on crew pushes (`crew_pushes_min_app_version`).
- **Also merged, each waiting on phones and shipping in 1.6.0:** Money piece 1 · Money in the event (PR 96, `money-1.md`); Nudges piece 1 (PR 99, `nudges-1.md`); Notifications piece 1 · What always gets through (PR 111, `notify-1.md`); What's new piece 1 · The preview after an update (PRs 110 and 112, `whats-new-1.md`), which means **every store release, hotfixes included, needs preview cards** (`docs/RELEASES.md`); the Android sign-in fix (PR 119: the Turnstile check waits 30 seconds and retries once; confirm on a real Android phone once on Play).
- **Sprint 18 · The website** is back in progress (Caleb merged Part A, PR 90, on Dec 16). Parts B (create flow, PR 117) and C (guest page, PR 116) are merged; Caleb tried them together on his Mac's local stack on Dec 17. Part D (the app's claim of web answers, PR 118) merged on Dec 18, so every part is in and the Sprint 18 close is next. If not done yet, its guest and host functions need deploying to staging with `--no-verify-jwt`, and `RESEND_API_KEY` set there. Releasing 1.6 from `main` also puts the guest page live.
- **Birthday autopilot** (`bday-1` to `bday-3`) has approved plans (Caleb, Dec 17) in the project's files, not yet in the repo. `bday-1` can start now that PR 118 has merged (both touch the member and You pages); it adds its envelope to the after-Home gate at `order` 0 and keeps the tour's line. `money-2` waits until Caleb says. Notifications pieces 2 to 4 need boards and answers.
- **Sprint 17 · One-off events and guests** is in `dev` (PR 66) and ships with the next release. **Sprint 17.6 · roundsapp.net for the stores** is live; its live checks wait on Caleb. **Sprint 17.5 · Android:** 1.5.1 is on Google Play's closed test.
- **Releases:** 1.5.0 (iOS) and 1.5.1 (first Play build). `main` also holds unreleased 16.7 and the `/sprint` rework, so the Release check fails on web-only pull requests into `main` until the next release raises the version. Never press "Update branch" on a bring-back pull request.
- **Testing** (Caleb, Dec 13): the full suites run on GitHub; a thread runs only the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally, and still makes goldens locally with CI's Flutter (`docs/board-shots.md`).
- **Waiting on Caleb's phone steps:** Sprints 6 to 16.7, 17, 17.6, Chat pieces 1, 2 and 4 to 6, Money piece 1, Nudges piece 1, Notifications piece 1, What's new piece 1 and Tour piece 1. Marking each done, and its tag, is Caleb's.
- **Environments** (`docs/RELEASES.md`): staging `staging-dev` follows `dev`; live changes only with a release merged into `main`. Never `supabase db push` to either. Tags come from GitHub workflows only.
- **Last note:** `docs/sprints/tour-1.md`. The one before is `docs/sprints/whats-new-1.md`.

## Next three tasks

1. **Real phones** (Caleb): `docs/sprints/tour-1-phone-steps.md` once the simulator follow-up fix is in, then `chat-1-phone-steps.md`, `chat-2-phone-steps.md`, `chat-4-6-phone-steps.md`, `money-1-phone-steps.md`, `nudges-1-phone-steps.md`, `notify-1-phone-steps.md` and `whats-new-1-phone-steps.md` against staging (the What's new steps need a build with version 1.6.0 over 1.5).
2. **The Sprint 18 close, and `bday-1`.** Decide how PR 118's web answers toast and the tour's offer share a first arrival; the tour's follow-up fix is the natural place (`docs/handoff/open-questions.md`).
3. **1.6.0 release prep** (`docs/RELEASES.md`): raise `pubspec.yaml` and `AppConfig.versionName` to 1.6.0; write 1.6.0's notes with What's new and "Preview cards" matching `release_cards.dart` (and decide whether `notify-1`'s line or "Take the tour, in Settings" takes an Also new slot); run the tour's pick again and replace `docs/tour-pick.md`; `python3 scripts/release.py check`.

## The rest of the hand-off

- `docs/handoff/open-questions.md`: questions earlier sprints left for Caleb.
- `docs/handoff/decisions.md`: decisions a later sprint must know that aren't in the plan yet.
- `docs/handoff/for-source-docs.md`: what to carry back to the claude.ai docs.
