# Nudges piece 1 · Part B · Who hasn't

Built Dec 15, 2026 on `nudges-1/who-hasnt`, from `docs/sprints/nudges-1-plan.md`, Part B, with the change Caleb approved on Dec 14 (`nudge_all`'s lists, and Parts B and C side by side with one slot for C's row). The whole piece goes on one branch and one pull request into `dev` (Decided 3), so this part has no pull request of its own.

The close folds this note into `docs/sprints/nudges-1.md`.

## What was built

Builds lines 1, 2 and 3.

- **The way in** (`V2NudgeEvent`): in Who's coming, a "Waiting on 4" pill beside the faces, only for the event's host, only on an event that isn't cancelled, and only while someone is waiting. It opens Who hasn't inside the tab (Motion 10, as every pushed page). A new count crossfades over the last (Motion 13 tile 6). `lib/features/waiting/waiting_button.dart`, placed by `lib/features/event/whos_coming_card.dart`.
- **Who hasn't** (`V2NudgeWho`): "Still waiting on", "4 people. One push each, even for someone on two lists.", then No answer yet, Haven't paid and Bringing nothing yet, each with its count, as two-per-row tiles: a face, the name, and "Asked 5 days ago", the amount owed or "Nothing claimed". A list with nobody on it is left out; with nobody at all it says so and has no button. `who_hasnt_screen.dart` (state) and `who_hasnt_page.dart` (layout), with `waiting_tile.dart` and `waiting_words.dart`.
- **Nudge all** (`V2NudgeSent`, Motion 32): "Nudge all 4" calls `nudge_all` once. The button gives way to a disabled "Nudged today" with "4 people got one push each. You can nudge again tomorrow.", and each tile's mint tick pops in, one after another (`nudge_all_bar.dart`, `nudged_tick.dart`). With Reduce Motion they all crossfade. Reopened inside the 24 hours it reads Nudged today straight away. A second Nudge all inside 24 hours (pressed on another phone) says so and shows Nudged today; one that can't be sent says so with Retry; offline the button can't be pressed.
- **The slot for Part C:** `WhoHasntPage.autoRow`, under the lists with `space-5` above, before the pinned Nudge all. After Part C's branch merged in, `WhoHasntScreen` fills it with `AutoNudgesRow` once the event's title is read, and the `V2NudgeAuto` shot (the sheet opened from that row, answers and payments on, every 2 days) and its goldens were added in `nudges_1_who_shots.dart`.
- **The bell and the push tap:** `event_nudge` is a `PushKind`; tapping one, or its bell row, opens the event page in Home. Its bell row reads as today's nudge to reply when it only asks to answer, "Jordan nudged you about Friendsgiving, Sat, Nov 28." otherwise, and "A reminder about Friendsgiving, Sat, Nov 28." with the bell when Rounds sent it. Asking to answer, it asks your RSVP like `rsvp_nudge`.
- **Repository:** `WaitingRepository` with `SupabaseWaitingRepository` (`event_waiting`, `nudge_all`), errors read by SQLSTATE alone (`waiting_failure.dart`).

## What was left out, and why

- **The `bring` kind in `nudge_kind.dart`.** The plan allowed it, but no screen sends a single bring nudge, so it would be unused code. The server has it (Part A).
- **The Waiting on pill popping in** as it first appears: the count is read with the page, so it is there when the page shows. Only a change of count moves.
- **Choosing which lists Nudge all covers:** `nudge_all`'s `asks` is there for Chat piece 6, but this screen always nudges every list (plan, Not yet).

## Schema changes

None. Part A's migrations are unchanged.

## Decisions made along the way

Default, waiting on Caleb, unless said otherwise.

- **B1.** The ticks pop only on the tiles a Nudge all just reached, in this visit. Reopened the same day, Who hasn't shows Nudged today and no ticks, as `V2NudgeSent` draws it.
- **B2.** After a Nudge all, No answer yet reads "Asked today", since the server counts the nudge as the last time they were asked (Part A). The board still shows "Asked 5 days ago" there; the golden shows "Asked today".
- **B3.** The `event_nudge` bell row's words are new strings (`inboxEventNudge`, `inboxEventNudgeAuto`), as no board draws the row. An automatic one has the bell icon, as the Automatic nudges row does.
- **B4.** Waiting on shows on any event that isn't cancelled, past ones too, as someone can still owe for one.
- **B5.** With Waiting on beside the faces, the "8 going · 1 maybe · 1 no reply" line moves under them, as one row was too narrow for both on a small phone.
- **B6.** A refusal (not the host any more, or the event gone) shows the event's "not found" way back, not a retry. A Nudge all refused that way says "Something changed since this loaded" with Retry, which reloads.
- **B7.** The tick's size and offsets are new hand-written amounts in `lib/core/theme/nudge_amounts.dart`, each named with the board it comes from, as no token names them.

## Names added or changed

None new in `docs/names.json` (Part A added `event_waiting`, `nudge_all` and `event_nudge`). New strings in `lib/l10n/app_en.arb` start `waiting`, `nudgeAll` and `inboxEventNudge`.

## For the other parts

- **Outside `lib/features/waiting/`**, this part touched: `app_routes.dart` and `app_tabs.dart` (the route), `push_kind.dart` and `push_target.dart` (the push tap), `lib/features/inbox/` (the bell row: `inbox_item.dart`, `inbox_row_reader.dart`, `inbox_words.dart`, `inbox_picture.dart`), `lib/core/theme/theme.dart` (exports `nudge_amounts.dart`), and in tests `app_harness.dart` (a `waiting` fake, nobody waiting by default) and `event_board.dart` (`FriendsgivingBoard.waiting` and `.online`).
- **Chat piece 6** can reuse `WaitingButton` with `waitingCount(ref, eventId)`, and `nudgeAllProvider` / `NudgeAllBar` for Nudge all.

## Known bugs and rough edges

None known.

## Done-when checks

- **1.** Passed for the screen: `who_hasnt_screen_test.dart` (the lists, host only, nobody else sees the button); the lists themselves are Part A's `nudges_flow_test.sql`.
- **2.** Passed: `who_hasnt_screen_test.dart` (one `nudge_all` call, Nudged today, can't be pressed twice); one push per person is Part A's `nudges_flow_test.sql`.
- **3.** Passed: `who_hasnt_screen_test.dart` (pressed again inside 24 hours says so, reopened reads Nudged today), `supabase_waiting_repository_test.dart` (RD016 and when it comes back).

## Phone steps

The close writes them for the whole piece. For this part:

1. Sign in as Jordan, open an event Jordan hosts where someone hasn't answered. Who's coming shows "Waiting on 1" (or more).
2. Tap it: Who hasn't lists them. Tap Nudge all: the button turns to Nudged today, a tick pops on each tile.
3. On another phone signed in as that person, the push arrives and opens the event.
4. Go back and reopen Who hasn't: it still reads Nudged today.
5. As a guest of that event, Who's coming has no Waiting on.

## Checks

Run on this branch on Dec 15, 2026:

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/waiting test/features/inbox/inbox_event_nudge_test.dart`: 30 passed.
- `flutter test test/features/inbox test/core/pushes test/features/event`: 667 passed.
- `flutter test test/board_shots/board_shots_test.dart`: 334 passed before Part C merged, every existing golden unchanged. The new goldens (`V2NudgeEvent`, `V2NudgeWho`, `V2NudgeSent`, and after the merge `V2NudgeAuto`, with their dark twins) were made with `--update-goldens --name V2Nudge` only; `V2NudgeWho` and `V2NudgeSent` were made again after the merge, with the Automatic nudges row in place.
- After the merge with Part C: `flutter test test/features/waiting test/features/manage test/features/your_groups test/features/groups test/features/inbox/inbox_event_nudge_test.dart`, 230 passed; the board-shot suite, 338 passed.
- Flutter 3.50.3, as CI.
