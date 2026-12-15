# Chat piece 5 · Part B · The live cards

Built Dec 15, 2026 on `chat-5/card-views`, cut from `chat-4/groundwork` (Part G, a503d2e). It has no pull request of its own. It reaches `dev` through the Chat 5 join (`chat-5/live-cards`), with Part A (`chat-5/server`). From `docs/sprints/chat-5-plan.md`, Part B, and `docs/sprints/chat-4-6-together.md`.

The close folds this note into `docs/sprints/chat-5.md`.

## What was built

- **The "Design:" commit for piece 5** (ac4f8a6). It copies V2ChatCardRsvp, V2ChatCardPoll, V2ChatCardGone and V2ChatCardOld, each with its dark twin, from the Chat canvas into `design/screens/` byte for byte. It lists them in `design/INDEX.md` and `design/index.json` under "Chat piece 5 · Live cards".
- **The event card (V2ChatCardRsvp).** `EventLiveCard` shows who made it and when, the name, and the day, time and place. Going, Maybe and Can't go use `AppChoice` in its card style. `HostRow`, piece 6's slot, sits under the answers. The foot shows the going faces, "4 going · 1 maybe", and Open.
- **The date poll card (V2ChatCardPoll).** `PollLiveCard` and `PollLiveDay` show who started it, the name, and "Which days work for you? · 7 PM". Each day has its tile, weekday and "3 of 7 can", with Can and Can't. The card shows at most 4 days, then "and N more days". The foot reads "N of M answered", or "· Dana picks the day" once you have voted on every day.
- **The dimmed card (V2ChatCardGone).** `GoneLiveCard` is shown at `closedOpacity`, with the name struck through and "Cancelled. Nothing to answer any more." or "Deleted. Nothing to vote on any more." It has no choices and no Open, so nothing on it can be tapped.
- **One card that changes in place.** `LiveCard` reads `chatCardProvider(eventId)`. It shows the grey line until the card is read, then crossfades to the event card, the poll card or the dimmed card (Motion 42, in `durationFast`, and the fast crossfade under Reduce Motion). A poll whose day is picked turns into its event card in place. Counts tick, and a face drops in (`TickIn`, `ChatCardFaces`).
- **Answers and votes** show the moment you tap them (`chat_card_edits.dart`) and save through the event page's own calls, `EventsRepository.answer` and `PollsRepository.vote`. If one fails, the card goes back to how it was and a toast with Retry appears. On success the event page and Home lists are read again.
- **Live changes.** `SupabaseChatCardsRepository` reads `chat_card_events` and listens on one channel per card:
  - `rsvps` inserts and updates for the event
  - `event_messages` inserts in the event's own chat, which is how a cancel or a pick is heard
  - `date_poll_votes` for the poll's days (`SupabasePollVoteChanges`)
  
  A change triggers one read again. Several changes close together are combined into one read, and nothing is read while your own tap is saving.
- **`MadeCard`**, G's slot, shows an `event_made` or `poll_started` line as its `LiveCard`. Bring and cost lines stay grey lines (Caleb, Dec 14).
- **The headcount's event card** (`HeadcountEventCard`, Chat piece 2) is now the same `LiveCard`. It opens in the Crew tab.
- **Three icons** from the boards: `calendarAdd`, `calendarDays` and `calendarOff`.

## What was left out, and why

- **The line in other chats when a plan is cancelled** ("Sam cancelled Leftovers lunch", drawn on V2ChatCardGone). The plan gives no part a server change for it. `events` is not in Realtime, so a cancel shows live only through the cancel line in the event's own chat. A card for that event in the crew chat or another chat dims the next time it is read (opening the chat, or any answer or vote on it). It is listed under "For the join" below.
- **V2ChatCardOld's own look.** That board draws the existing "Update Rounds to see this" line for a kind a phone doesn't know. Its golden is the existing line, and nothing new was built for it (plan: "Default: no new message kind").

## Schema changes

None. This part builds against Part A's `chat_card_events` and `date_poll_votes` in Realtime.

## Decisions made along the way

- **5B1.** The card's faces stop at 4, as `ChatCardFaces` draws them everywhere (Chat piece 2). The board's "going" state draws 5.
- **5B2.** The headcount's card has no time in its header, as before. It names the event's host ("Morgan made an event"), since its message doesn't say who made it.
- **5B3.** Each card on screen makes one read and listens on one Realtime channel. It stops when the card scrolls away (`autoDispose`). A batched read for the whole thread was left for later.
- **5B4.** Open goes to the event in the tab the chat was opened from (Crew, Events, else Home). The headcount's card always opens in Crew, as it did.
- **5B5.** A poll that became an event keeps "Dana started a date poll" in its header.
- **5B6.** "· Dana picks the day" shows only to someone other than the host, once they have voted on every day the card shows.
- **5B7.** An event card with no answers yet reads "No answers yet".
- **5B8.** `HeadcountEventCard` keeps its `zone` and `today` parameters, which it no longer uses, so `ChatCardView`'s call to it is unchanged. `/prune` can take them out after the join.
- **5B9.** A face shows the person's own initial, yours included. Words say "You".

## Names added or changed

No tables or server functions. New strings, each marked "Chat piece 5, Part B" in `app_en.arb`:

- `chatCardStartedDatePoll` (the name `chatCardStartedPoll` was already taken by piece 2)
- `chatCardGoingMaybe`
- `chatCardNoAnswers`
- `chatCardPollAskAt`
- `chatCardAnsweredHostPicks`
- `chatCardMoreDays`
- `chatCardOpen`
- `chatCardOpenLabel`
- `chatCardCancelled`
- `chatCardPollGone`
- `chatCardEventLabel`
- `chatCardPollLabel`

`LiveCardAmounts` (`goneIcon` 20, `openChevron` 16, `daysShown` 4) is exported from `theme.dart`.

## Shared files touched

These were kept to small additions:

- `lib/core/widgets/icons/app_icons.dart`: three icons
- `lib/core/theme/theme.dart`: one export
- `lib/l10n/app_en.arb` and its generated files: additions only
- `test/support/app_harness.dart`: a `chatCards` parameter, defaulting to `FakeLiveChatCards`
- `test/support/fake_events_repository.dart`: `detailOf`
- `test/support/fake_chat_cards_repository.dart`: `changes` and `announce`
- `test/board_shots/board_shots.dart`: one import and one line
- `docs/built-boards.json`: four entries

## For the join

- Merge this branch with `chat-5/server`. Expect conflicts only in the shared files above, `board_shots.dart` and the strings file. Keep both sides.
- Run the card against the local stack once. `chat_card_events` must return `days[].option_id`, and `date_poll_votes` must be in the `supabase_realtime` publication. `ChatCardEvent.fromRow` (G's) reads the rest.
- When planning, consider a cancel line in other chats, written by the server like the event's own. It would make a crew chat card dim live (see "What was left out"). The plan doesn't ask for it.

## Known bugs and rough edges

- A cancel heard only on the next read in chats other than the event's own (above).
- A thread with many cards reads each one separately (5B3).

## Look changes

- `V2HeadcountDone` and `DarkV2HeadcountDone` (chat-2): the headcount's event card is now the live card. The header shows the made-it line and icon tile, the place line is under the name, Going, Maybe and Can't go are in the card's choice style, and the foot shows the going faces, "4 going" and Open. The plan expects this ("Default: the headcount's event card … becomes this card").
- New: `V2ChatCardRsvp`, `V2ChatCardPoll`, `V2ChatCardGone` and `V2ChatCardOld`, each light and dark. Each golden draws its board's first state. The counts are out of 7, the test people, where the boards have 9.

## Done-when checks

| Line | Where |
| --- | --- |
| 1 | `test/features/chat_cards/live_card_test.dart`: the event card's parts, answering on it, an answer made elsewhere |
| 2 | the same file: the poll card votes, 4 days then "and N more days" |
| 3 | the same file: a friend's answer and vote land live, a face drops in |
| 4 | the same file: a pick turns the poll card into the event card |
| 5 | `test/features/headcount/make_headcount_event_test.dart`: the headcount's card is `EventLiveCard`, opens in Crew, and dims when cancelled |
| 6 | `live_card_test.dart`: a cancel and a deleted poll dim the card, with nothing to tap |
| 8 | `live_card_test.dart`: an event the reader can't see, a failed read, and bring and cost lines keep the grey line |
| 9 | the goldens above (small and large phones are the close's) |

`test/features/chat_cards/chat_card_edits_test.dart` covers how a card shows the moment you tap.

## Phone steps

On two phones in The Usuals, after the join:

1. Make an event from a message.
2. Both phones should see the event card. Answer Going on one, and the other's count should tick within a few seconds. Open the event page, and the answer should be there.
3. Start a date poll from a message, and vote Can on a day on each phone.
4. As the host, pick a day. The card should turn into the event card for that day.
5. Cancel the event from its page. Its card in the event's chat should dim at once. In the crew chat it dims when the chat is opened again.

## Checks

- `flutter analyze`: no issues
- `python3 scripts/check_all.py`: clean (names, refs, 1801 Dart files, release guards, push words, 163 built boards)
- `flutter test` on `test/features/chat_cards`, `chat_plan`, `headcount`, `poll`, `chat`, `chat_poll` and `event`: 954 passed
- `test/board_shots/board_shots_test.dart`: every golden passes after the two look changes above were remade on purpose

The full suite runs on CI at the join.
