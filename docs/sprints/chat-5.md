# Chat piece 5 · Live cards

Dates: Dec 15 to 16, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in the next release once Caleb has checked it on phones.

Plan: `docs/sprints/chat-5-plan.md`, approved by Caleb on Dec 14, 2026 (11:00 PM Central), with `docs/sprints/chat-4-6-together.md`. Parts A and B were built side by side on their own branches and joined onto `chat-5/live-cards` for one pull request, [PR 101](https://github.com/CalebTB/Rounds/pull/101), merged into `dev` on Dec 15 (11:07 PM Central), after piece 4. Part notes:

- Part A · Server: [`chat-5-part-a.md`](chat-5-part-a.md) (`chat-5/server`)
- Part B · The cards: [`chat-5-part-b.md`](chat-5-part-b.md) (`chat-5/card-views`)

The groundwork both parts built on is piece 4's Part G ([`chat-4-part-g.md`](chat-4-part-g.md)). Caleb's simulator fixes in [PR 102](https://github.com/CalebTB/Rounds/pull/102) changed the gone poll card's words, [PR 104](https://github.com/CalebTB/Rounds/pull/104) (merged first) made crew chat cards open over the chat, and [PR 106](https://github.com/CalebTB/Rounds/pull/106) makes the host Going on every new event, so a new event's card starts at "1 going". The close for pieces 4 to 6 is on `chat/close-4-6`; phone steps in [`chat-4-6-phone-steps.md`](chat-4-6-phone-steps.md).

## What was built

From the four boards and their dark twins copied into `design/` by Part B's "Design:" commit (ac4f8a6):

- **The event card** (`V2ChatCardRsvp`, Builds 1). In place of piece 4's "Sam made …" line: who made it and when, the name, day, time and place, Going, Maybe and Can't go (yours filled plum), the going faces, "4 going · 1 maybe" and Open. Answers save through the event page's own call, so both always agree.
- **The date poll card** (`V2ChatCardPoll`, Builds 2). Each day's tile, "4 of 7 can", Can and Can't, "6 of 9 answered" and Open; at most 4 days, then "and N more days". Votes go through `vote_on_poll`.
- **Live** (Builds 3). A friend's answer or vote lands on every phone with the chat open: the count rolls and a face drops in (Motion 42).
- **Poll to event** (Builds 4). When the host picks a day, the poll card crossfades into that day's event card in place.
- **One event card** (Builds 5). The headcount's event card in the crew chat (piece 2) is now this card, with answers that work. In a crew chat, Open grows the card into the event over the chat with no tab bar, as PR 104 set up (`LiveCard.crewChatGroupId`, `EventCardOpener.overCrewChat`).
- **A card follows its plan** (`V2ChatCardGone`, Builds 6). A cancelled event or a called-off date poll dims its card, strikes the name through and reads "Cancelled. Nothing to answer any more." or, for the poll, "Cancelled. Nothing to vote on any more." (Caleb, Dec 15). Nothing on it can be tapped.
- **On your phone it lands as a card** (Builds 7): Motion 45 from piece 4.
- **Who sees what** (Builds 8). Someone who can't see the event keeps piece 4's nameless line, and no card. People you blocked are left out of every count and face.
- **Older phones** (Builds 9, `V2ChatCardOld`). A phone without this piece shows the grey line; a 1.5 phone shows nothing in an event chat; an unknown kind still reads "Update Rounds to see this".

## What was left out, and why

- Everything on the plan's "Not yet" line: cards for bring list items or costs (they stay grey lines, Caleb, Dec 14), a Secret Santa card, cards on the guest web page, answering from a push. The host's row is piece 6's.
- **A cancel line in other chats** ("Sam cancelled Leftovers lunch", drawn on `V2ChatCardGone`'s crew chat). The plan gives no part a server change for it, and `events` isn't in Realtime. A card dims at once in the event's own chat, where the cancel line is heard; in the crew chat it dims the next time it's read (opening the chat, or any answer or vote on it). Since Caleb's Dec 15 call, cards are made only in the crew chat, so this is now the common case. It's in the open questions.
- **A batched read for the whole thread** (5B3): each card on screen reads and listens on its own.

## Schema changes

| Migration | Adds | Changes |
| --- | --- | --- |
| `20261215053000_chat_card_events.sql` (Part A) | function `chat_card_events(event_ids uuid[])`, security definer, cut to the events the caller reaches | `date_poll_votes` joins the `supabase_realtime` publication |

**Errors:** RD080 `too_many_ids` (more than 50 ids). RD081 to RD084 stay set aside, unused. The next free code is **RD085**.

## Decisions made along the way

**Caleb's**

- Cards only for things you answer: events and date polls (Dec 14, with the plan).
- **A called-off date poll's card reads "Cancelled"** (Dec 15, on the simulator), as the poll's own menu says Cancel; the plan and board said Deleted.
- **The host is Going on every new event** (Dec 15, PR 106), so a new event's card reads "1 going" before anyone answers.

**Part A**

- **5A1.** The row's shape is G's, with `host_id`; rows come in the order asked, each once; empty face lists are `{}`.
- **5A2.** Counts and faces include only people the event still reaches; web guests aren't counted.
- **5A3.** Blocks are one way: people you blocked are left out of your counts; someone who blocked you is still counted.
- **5A4.** "Answered" on a date poll is anyone asked with a vote; the host always counts as answered.
- **5A5.** The read runs as its owner (it needs `event_audience`), checks the caller first and cuts every row to `my_event_ids()`.
- **5A6.** At most 50 ids a call.
- **5A7.** `date_poll_votes` keeps its key; the phone hears a Realtime delete only as "read the card again".

**Part B**

- **5B1.** Faces stop at 4, as everywhere in the chat (the board draws 5).
- **5B2.** The headcount's card names the host ("Morgan made an event") and shows no time.
- **5B3.** One read and one Realtime channel per card on screen, stopping when it scrolls away.
- **5B4.** Open goes to the event in the tab the chat came from; in a crew chat it grows over the chat (the join, after PR 104).
- **5B5.** A poll that became an event keeps "Dana started a date poll" in its header.
- **5B6.** "· Dana picks the day" shows to everyone but the host once they've voted on every day shown.
- **5B7.** An event card with no answers reads "No answers yet" (rare now the host is Going).
- **5B8.** `HeadcountEventCard` keeps its unused `zone` and `today` parameters; `/prune` can take them out.
- **5B9.** A face shows the person's own initial, yours included.

**The join**

- `planEvent` / `calendarAdd` and `planPoll` / `calendarDays` draw the same calendars at stroke 2 (piece 4's hold menu) and 2.2 (this piece's card tiles), as their boards do. Both kept; a `/prune` candidate.
- Piece 4's line tests and the `V2ChatMadeLines` shot run with no card read, which is the line a phone shows when it can't read the card.

## Names added or changed

In `docs/names.json`, under server functions: `chat_card_events`. No table, tab or rename. Strings start `chatCard` (`chatCardStartedDatePoll`, `chatCardGoingMaybe`, `chatCardNoAnswers`, `chatCardPollAskAt`, `chatCardAnsweredHostPicks`, `chatCardMoreDays`, `chatCardOpen`, `chatCardOpenLabel`, `chatCardCancelled`, `chatCardPollGone`, `chatCardEventLabel`, `chatCardPollLabel`). Icons `calendarAdd`, `calendarDays`, `calendarOff`. `LiveCardAmounts` in the theme.

## Look changes

From PR 101: `V2HeadcountDone` / `DarkV2HeadcountDone` (the headcount's card is now the live card); new goldens `V2ChatCardRsvp`, `V2ChatCardPoll`, `V2ChatCardGone`, `V2ChatCardOld`, light and dark (counts out of the 7 test people where the boards have 9). From PR 102: `V2ChatCardGone` (the poll's words say Cancelled). The close changes no golden.

## Known bugs and rough edges

- A cancel shows live only in the event's own chat (above).
- Reading `date_poll_votes` directly (the event page's Find a date card) still shows a blocked person's vote; only the card's counts leave it out. Unchanged from before.
- A thread with many cards reads each one separately (5B3).
- The Events list doesn't update live when a friend makes an event or poll; it shows on the next load. Caleb said that's fine for now (Dec 15).
- `V2ChatCardGone` in `design/` still says "Deleted" and draws a cancel line in the crew chat that the app doesn't post; the Chat canvas board was redrawn on Dec 16 ("Cancelled") and waits for a "Design:" commit.

## Done-when checks

1. **Passed** in `test/features/chat_cards/live_card_test.dart` (the card's parts, answering on it, an answer made on the event page) and `chat_card_events_test.sql`. Caleb saw the cards on two simulators on Dec 15. **Not run:** real phones (phone steps 4).
2. **Passed** in `live_card_test.dart` (votes, 4 days then "and N more days"). **Not run:** real phones (phone steps 5).
3. **Passed** in `live_card_test.dart` on fake live changes. **Not run:** Realtime on staging on two real phones within a few seconds (phone steps 4 and 5).
4. **Passed** in `live_card_test.dart` (a pick turns the poll card into the event card). **Not run:** real phones (phone steps 5).
5. **Passed** in `test/features/headcount/make_headcount_event_test.dart` (the headcount's card is `EventLiveCard`, answers work, opens over the crew chat, dims when cancelled). **Not run:** real phones (phone steps 6).
6. **Passed in the event's own chat** (`live_card_test.dart`: a cancel and a called-off poll dim the card, nothing to tap). **Not as planned in other chats:** a crew chat card dims on its next read, not at once (above). **Not run:** real phones (phone steps 7).
7. **Passed** in `chat_card_events_test.sql` (43 checks, as the seven test people and signed out) and the close's access audit (`chat-6.md`, "Checks at the close").
8. **Passed** in `live_card_test.dart` (a line the reader can't read as a card keeps the line). **Not run:** a phone without this piece, and a 1.5 phone (phone steps 8).
9. **Passed for the goldens:** all four boards, light and dark, match on `dev` (CI's board-shot suite). **Not run:** small and large real phones at the largest text (phone steps 9).

## Where the next piece picks up

See `chat-6.md`, which closes all three.
