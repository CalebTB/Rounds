# Chat piece 6 · Part B · The host's "haven't answered" row

Built Dec 15, 2026 on `chat-6/host-row`, cut from `chat-4/groundwork` at `a503d2e` (Part G). From `docs/sprints/chat-6-plan.md`, Part B, and `docs/sprints/chat-4-6-together.md`. No pull request of its own: the Chat 6 join merges it onto `chat-6/suggest` with Part A and G, and opens "Chat 6 · Suggestions" into `dev`. It merges after chat-5 and nudges-1.

The close folds this note into `docs/sprints/chat-6.md`.

## What was built

Builds 6 (V2ChatCardWaiting and its dark twin).

- **`HostRow(event:, viewerId:)`** in `lib/features/chat_cards/host_row.dart`, G's slot, which piece 5's event card shows under its answers.
  - **Who sees it.** Only the host (`viewerId == event.hostId`), only for an open event (not cancelled, not still a date poll), only before it starts (a timed event before its moment; an all-day one before its day on the phone), and only while the card counts fewer answers than people asked. Otherwise it reads nothing and shows nothing.
  - **What it reads.** nudges-1's `event_waiting(event_id)`: the `answer` list and `nudge_all_back_at`. The pay and bring lists stay on Who hasn't (plan, Decided).
  - **What it shows.** The faces (`AppAvatarStack`, xs), "3 haven't answered", "One push each. Rounds asks politely." and Nudge 3 (a small primary `AppButton`). Once nudged: a compact mint "Nudged today" chip with its check, and "You can nudge again tomorrow." (or "… at 8:30 PM." when it comes back later today).
  - **Nudge** calls `nudge_all(event_id, asks => {answer})`. While it sends, the button shows "Nudging" and can't be tapped again.
  - **Tapping the words** opens the event page in the chat's tab, until Who hasn't is in `dev` (B3).
- **The repository** in `lib/features/chat_suggest/`:
  - `CardWaiting`, `CardWaitingPerson` (`card_waiting.dart`), with `backAt(now)`: when Nudge comes back.
  - `CardWaitingRepository` and `NudgeAllTooSoon` (`card_waiting_repository.dart`), `SupabaseCardWaitingRepository`.
  - `cardWaitingRepositoryProvider`, `cardWaitingProvider` (keyed by `CardWaitingKey`: event id, answered, asked), `cardNudgeProvider` and `CardNudgeController` (`card_waiting_providers.dart`).
  - `HostRowView` (`host_row_view.dart`): how the row looks, and Motion 32 on the card.
- **Errors** reuse `NudgeFailure` and `nudgeProblemForCode` from `lib/features/nudge/` (read only, not changed). RD016's detail gives when it comes back.
- **10 strings**, all `hostRow…`, added at the end of `lib/l10n/app_en.arb`, with `lib/l10n/generated/` remade and its header put back by hand.

## What was left out, and why

- **The board shot of V2ChatCardWaiting** (the whole crew chat with the card) and its `docs/built-boards.json` entry. That screen needs piece 5's card (`made_card.dart`, 5B's), which isn't on this branch. The row has goldens of its own meanwhile (Checks). The Chat 6 join, or the close, adds the board shot once 5B is joined.
- **The "Design:" commit.** Part 6A makes it for piece 6's boards, per the coordinator.
- **Opening Who hasn't.** Its screen and route are nudges-1 Part B's (`lib/features/waiting/`), being built at the same time and not on this branch (B3).
- **No server change.** Everything it calls is nudges-1 Part A's, pushed on `nudges-1/who-hasnt`; it is built and tested against a fake (`test/support/fake_card_waiting_repository.dart`) until nudges-1 is in `dev`. That branch was not merged in.

## Schema changes

None. `docs/names.json` is unchanged: `event_waiting` and `nudge_all` come with nudges-1.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **B1.** The row's faces and count come from `event_waiting`'s answer list, not the card: `chat_card_events` gives counts and faces of who did answer, not of who didn't.
- **B2.** The list is read again whenever the card's `answered` or `asked` changes, as when a friend answers live. The last list stays on screen while the new one loads, so the row doesn't blink.
- **B3.** Until Who hasn't is in `dev`, tapping the words opens the event page (`AppRoutes.eventOn`) in the chat's tab, where nudges-1 puts "Waiting on 4". **For the join:** once nudges-1 has merged, point `_openWhoHasnt` in `host_row.dart` at Who hasn't's route.
- **B4.** The board says "You can nudge again tomorrow." When Nudge comes back later the same day (nudged at 11 PM yesterday, so back at 11 PM today), it says "You can nudge again at 11 PM." instead, so Done when 6's "says when it comes back" holds.
- **B5.** The row also reads "Nudged today" when every one of them already had an answer nudge in the last 24 hours, from anyone (a single Nudge on the guest list, say). `nudge_all` would send nothing then and not use up the host's once a day. It comes back when the first of those runs out.
- **B6.** If Nudge sent nothing new (`back_at` null, for B5's reason), the row still reads "Nudged today", back in 24 hours on this phone.
- **B7.** A Nudge refused as too soon (RD016, after Who hasn't's Nudge all) shows no toast: the row turns to "Nudged today" with when it comes back. Nobody waiting any more (RD017) shows "Everyone has answered, so there's no need to nudge" and reads the list again. The event changed (cancelled, not found, refused) shows "Couldn't nudge. Something changed since this loaded." with Retry to read again. No connection shows "Couldn't send the nudges. …" with Retry to send again.
- **B8.** A failed read shows no row, as the guest list's Nudge does: the server still keeps Nudge to once a day.
- **B9.** At the largest text on a small phone the button or chip goes under the words (`TextAndEnd`). The chip, which never wraps, shrinks to the room it has.
- **B10.** Motion 32 on the card: the button settles into the chip over `durationBase` on `easeSettle`, and the line fades over `durationFast`. The card has no tiles, so there are no ticks. Under Reduce Motion both crossfade fast.
- **B11.** The faces use the shared `AppAvatarStack` at xs. Its xs stack overlaps by space-1, where the board draws space-2.

## Names added or changed

No tables or server functions. Dart: `CardWaiting`, `CardWaitingPerson`, `CardWaitingRepository`, `SupabaseCardWaitingRepository`, `NudgeAllTooSoon`, `CardWaitingKey`, `cardWaitingRepositoryProvider`, `cardWaitingProvider`, `CardNudge`, `cardNudgeProvider`, `CardNudgeController`, `HostRowView`, `HostRow.canShow`.

## For the other parts

- **5B.** Show `HostRow(event: event, viewerId: viewerId)` under the event card's answers, inside the card's padding, as G's note says. It needs nothing else: it reads the clock and the zone itself, and draws nothing when it doesn't apply. A test of the card needs `cardWaitingRepositoryProvider` overridden (`FakeCardWaitingRepository`) only where the viewer is the host.
- **The Chat 6 join.**
  - The strings file: this part's ten `hostRow…` keys are at its end; keep both sides.
  - B3: point the words at Who hasn't once nudges-1 has merged.
  - Add the V2ChatCardWaiting / DarkV2ChatCardWaiting board shot (the three states) once 5B's card is joined.
- **nudges-1.** Nothing changes there. The row calls `event_waiting(event_id)` and `nudge_all(event_id, asks)` exactly as Part A's note gives them (A15).

## Known bugs and rough edges

- Nudge's state from this phone lasts while the card is on screen; after that the row reads it from `event_waiting` again, which says the same.
- The row decides "before it starts" when it builds; a card left open across the start keeps its row until the next change redraws it. The server still sends only to who hasn't answered.

## Done-when checks

- **5.** Passed on the fake: `test/features/chat_cards/host_row_test.dart` ("Done when 5" group): the host sees the faces, "3 haven't answered" and Nudge 3. Nudge sends one answer nudge each and reads "Nudged today". A friend's card, signed out, everyone answered, after the start, an all-day event on its day, cancelled and polling show no row and read nothing. A friend answering counts down. Someone with nudges turned down is nudges-1's server's (A5), which the fake doesn't model; the row isn't told either way.
- **6.** Passed on the fake ("Done when 6" group): after Who hasn't's Nudge all the card reads "Nudged today" and when it comes back; a Nudge refused as too soon sends nothing and says when; everyone already nudged today reads nudged.
- On the real server with nudges-1 joined, the close checks both lines again.

## Phone steps

For the close, once chat-5 and nudges-1 are in: as the host, make an event from the crew chat, see "N haven't answered" on its card, tap Nudge, and check each friend who hasn't answered gets one push and the card reads "Nudged today". A friend's phone shows the card with no row. Tap Nudge on Who hasn't and check the card reads "Nudged today" too.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `flutter test test/features/chat_cards test/features/chat_suggest test/features/chat_plan`: 120 passed.
- `flutter test test/features/chat_cards/host_row_golden_test.dart`: 8 goldens, light and dark, before and nudged, at 390 points and at the largest text on 320 points, in `test/features/chat_cards/goldens/`. They aren't board shots, so `check_board_shots` doesn't list them.
- `flutter test test/l10n test/docs`: passed.
- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean (names, refs, 1791 Dart files, release guards, push words, 159 built boards).
- The full suite runs on GitHub CI with the join's pull request.
