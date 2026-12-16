# Hand-off

The one file a new chat reads first. `/handoff` rewrites it at the end of every sprint. It stays short: where things stand and what is next.

## Where things stand

- **Chat is built all the way through: pieces 1 to 6 are merged into `dev`.** Chat ships as one feature in pieces, not numbered sprints (Caleb, Dec 12); each piece runs `/sprint chat-<k> <part>` from its plan in `docs/sprints/`.
  - Piece 1 · Reactions and replies (PR 85, Dec 13; `docs/sprints/chat-1.md`). Piece 2 · Crew chat, headcount and polls (PR 93, Dec 14; `chat-2.md`, which took the deep dive's pieces 2 and 3, so there is no `chat-3`).
  - Pieces 4 · Messages that do things, 5 · Live cards and 6 · Suggestions were built side by side and closed together (PRs 100, 101, 102, Dec 15; notes `chat-4.md`, `chat-5.md`, `chat-6.md`; phone steps `chat-4-6-phone-steps.md`). With them: the crew chat's + makes events and date polls as cards (PR 107), the host is Going on every new event (PR 106), and Reduce Motion works on iPhone (PR 105).
  - Event chats stay about their event (Caleb, Dec 15): they offer only Add to bring list and Split it; Make an event and Start a date poll are the crew chat's.
  - Caleb tried every piece on two simulators. Pushes, two real phones and a phone still on 1.5 wait for real phones on staging. They ship with the next release, 1.6.0, which also turns on crew pushes (`crew_pushes_min_app_version`).
- **Money piece 1 · Money in the event is built and merged into `dev`** (PR 96, Dec 15; note `docs/sprints/money-1.md`, phone steps `docs/sprints/money-1-phone-steps.md`): a host's cost per person, paying your share from the event (and from a past event), the split offer on the host's Home and Split the cost. Caleb watched it on the simulator on Dec 14; Venmo and Cash App opening, the push, two phones and a 1.5 phone wait for real phones on staging. It ships with the next release.
- **Nudges piece 1 · Nudges is built and merged into `dev`** (PR 99, Dec 15; note `docs/sprints/nudges-1.md`, phone steps `docs/sprints/nudges-1-phone-steps.md`): the host's Waiting on, Who hasn't with Nudge all, automatic nudges at 9 AM in the event's zone, and a Nudges switch in Group settings. Caleb walked it on the simulator on Dec 15; the pushes, two phones, a 1.5 phone and the automatic run wait for real phones on staging. It ships with the next release.
- **Notifications piece 1 · What always gets through is built and merged into `dev`** (PR 111, Dec 16; note `docs/sprints/notify-1.md`, phone steps `docs/sprints/notify-1-phone-steps.md`). Notifications ships in pieces `notify-1` to `notify-4` (the deep dive's A to D). A mention, and a new time, place or cancel of a plan you said Going or Maybe to, now get past every Rounds mute and the Chat messages switch; a mention that breaks through is held for 10 minutes per sender per chat (`app_config.mention_breakthrough_minutes`). One rule in `send-push` (`always.ts`). The pushes wait for real phones on staging. It ships with the next release.
- **Next, in Caleb's order (Dec 13 and 14):** Chat is done, so Sprint 18 · The website, then `money-2` (a draft; the guest's half on the web, after Sprint 18).
- **Sprint 18 · The website** waited until Chat was built all the way through (Caleb, Dec 13); it now is, so the website comes back when Caleb picks it up. Its plan is approved; Part A is PR 90, held unmerged. Before it merges, its two migrations (`20261213072106`, `20261213074800`) take timestamps after `dev`'s last (`20261216060000`), its `rate_counts_kind_known` keeps every Chat kind, the definer list in `supabase/tests/crew_access_test.sql` is merged, and its tests count the host's Going on a new event (PR 106).
- **Sprint 17 · One-off events and guests** is in `dev` (PR 66, Dec 13), with Delete group and PR 81's fixes. Note `docs/sprints/sprint-17.md`. It ships with the next release.
- **Sprint 17.6 · roundsapp.net for the stores** is live (note `docs/sprints/sprint-17.6.md`); its live checks and badge files wait on Caleb.
- **Sprint 17.5 · Android:** 1.5.1 is on Google Play's closed test (12 testers for 14 days before production). Part B (an Android build in CI) is merged; the close needs the emulator.
- **Releases:** 1.5.0 (iOS) and 1.5.1 (first Play build). `main` also holds unreleased 16.7 and the `/sprint` rework, so the Release check fails on web-only pull requests into `main` until the next release raises the version. Never press "Update branch" on a bring-back pull request.
- **Testing** (Caleb, Dec 13): the full suites run on GitHub; a thread runs only the tests for what it changed, `flutter analyze` and `scripts/check_all.py` locally, and still makes goldens locally (`docs/board-shots.md`).
- **Waiting on Caleb's phone steps:** Sprints 6 to 16.7, 17, 17.6, Chat pieces 1, 2 and 4 to 6, Money piece 1, Nudges piece 1 and Notifications piece 1. Marking each done, and its tag, is Caleb's.
- **Environments** (`docs/RELEASES.md`): staging `staging-dev` follows `dev`; live changes only with a release merged into `main`. Never `supabase db push` to either. Tags come from GitHub workflows only.
- **Last note:** `docs/sprints/notify-1.md`. The one before is `docs/sprints/chat-6.md` (with `chat-4.md` and `chat-5.md`, closed together).

## Next three tasks

1. **Real phones** (Caleb): `docs/sprints/chat-1-phone-steps.md`, `chat-2-phone-steps.md`, `chat-4-6-phone-steps.md`, `money-1-phone-steps.md`, `nudges-1-phone-steps.md` and `notify-1-phone-steps.md` against staging, including the pushes, the automatic nudge and a phone still on 1.5. Then a 1.6.0 release can carry them all.
2. **Sprint 18 · The website** (PR 90, held): bring it up to `dev` as above, then its other parts from the approved plan.
3. **Chat follow-ups Caleb asks for** (`docs/handoff/open-questions.md`, from Chat pieces 4 to 6): the "Design:" commit for the five Chat boards redrawn on Dec 15 and 16 (and `V2ChatMadeLines`' golden with it), a cancel that's live on a crew chat's card, and whether a message may make a second plan.

## The rest of the hand-off

- `docs/handoff/open-questions.md`: questions earlier sprints left for Caleb.
- `docs/handoff/decisions.md`: decisions a later sprint must know that aren't in the plan yet.
- `docs/handoff/for-source-docs.md`: what to carry back to the claude.ai docs.
