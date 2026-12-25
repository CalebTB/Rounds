# Chat piece 2 · Part D · The headcount

Built Dec 14, 2026 on `chat-2/crew`, from `docs/sprints/chat-2-plan.md`, Part D. The whole piece goes on one branch and one pull request into `dev` (Decided), so this part has no pull request of its own.

The close folds this note into `docs/sprints/chat-2.md`.

## What was built

- **10. The + button**, beside the crew chat's message box, dimmed offline (going offline closes its menu). It opens the small menu, `V2ChatAddMenu`'s crew state, with Ask who's free. The button fills plum and its + turns to an X. The Poll item is left to Part E (see below). An event chat has no + yet.
- **11. Ask who's free** (`V2HeadcountAsk`): the question, an optional day on the phone's own date screen (the wheels on iPhone, Android's picker), which can be cleared, and Ask. Also opens from the empty crew chat's Ask who's free. The card arrives at the bottom of the thread with the thread's Motion 21 rise, which is Motion 42's unfold.
- **12. The headcount card** (`V2HeadcountCard`): "Priya asked · 12:43 PM", the question, the day, In, Maybe and Out with faces, a bar and a count, and "6 of 9 answered", where 9 is the group's members. Your answer is filled plum with a tick. Tap answers (light haptic), another changes it, yours takes it back. Answers land live over Realtime (Motion 42: the bar grows on Settle, a new face pops in, the count crossfades). Offline the rows are dimmed and take nothing. A failed answer goes back, with a toast and Retry.
- **13. Make it an event** (`V2HeadcountHost`, `V2CreateFromHeadcount`): under every open card. It opens New event filled in: the question as the name, the day, the group, and the mint "4 people said In. They'll be marked Going. The other 5 get the invite." banner with their faces. Sending calls `headcount_to_event`, not `create_event`.
- **14. The headcount becomes the event** (`V2HeadcountDone`, Motion 43): the form closes back to the crew chat, which goes to its newest. There, the success haptic fires and a toast reads "Lake day is made. 4 people are Going.". The headcount folds away, then the grey line "Priya made Lake day an event" and the event's card arrive in its place. Tapping the card opens the event (Motion 14). A cancelled event shows as cancelled on the card. A circle's event puts no line or card in the chat, and its headcount reads Closed.
- **15. Closing a headcount**: the hold menu on a headcount offers the reactions, Reply, Close (only to whoever asked, while it's open), Delete (to the asker) and Report (to everyone else). It has no Copy. A closed card reads "Closed", is shown at `closedOpacity` and takes no answers.

Boards: `V2ChatAddMenu` (crew state), `V2HeadcountAsk`, `V2HeadcountCard`, `V2HeadcountHost`, `V2CreateFromHeadcount`, `V2HeadcountDone` and their dark twins. Motion boards: `MotionHeadcountFill`, `MotionHeadcountEvent`.

## What was left out, and why

- The Poll item in the + menu, and the event chat's +: Part E's.
- A headcount in an event chat: on the plan's "Not yet".
- "Priya closed the headcount", the grey line on `V2HeadcountDone`: the server writes no line for a close (Part A), so there is nothing to show.

## Schema changes

None. The part uses Part A's `ask_headcount`, `answer_headcount`, `close_headcount` and `headcount_to_event`, and its `headcounts` and `headcount_answers` tables.

## Decisions made along the way

All default, waiting on Caleb.

- **D1.** Make it an event shows under every open card, dimmed and with its line "Once someone says In, anyone can make it an event." until someone is In. This is `V2HeadcountHost`'s second state. `V2HeadcountCard`'s board draws no button, so its golden differs there.
- **D2.** Once the event's card is in the thread, the headcount it was made from folds away (`MotionHeadcountEvent`: "The headcount folds away and the new event rises in its place"). `V2HeadcountDone` instead keeps the headcount, Closed, under the event card. The app follows the motion board.
- **D3.** The event's card in the chat is the Events tab's `EventCard` with its date tile, "4 going" and the Going badge, opened the way the tab opens it. The board's faces row and "You're going" line are not drawn.
- **D4.** Pressing Make it an event after someone else has made it (RD065), or after the headcount closed (RD067), or after nobody is In any more (RD070), closes the form back to the chat. The chat reads the card again and a toast says why: "It's already an event.", "This headcount was closed." or "Nobody's In anymore.", with Retry.
- **D5.** A headcount's event offers no guest list in "Who's it for". `headcount_to_event` takes `event_guests_on`, but a headcount is for the group.
- **D6.** "N of M answered" counts M as the group's members the reader can see, and never less than those who answered.
- **D7.** A quote of a headcount, in a reply, reads "Ask who's free". The crew chat card's last line reads "Priya asked who's free" or "Priya made an event".
- **D8.** A card has no double-tap Like: a double tap would hold back every row tap. The hold menu's reactions still work. The event's card has no hold menu.
- **D9.** While a headcount loads, its frame shows without rows. If it can't be read, it says "Couldn't load this." with Try again.
- **D10.** The Ask sheet is the app's standard sheet, with its X, as every other sheet in the app is. The board draws Cancel.
- **D11.** Rows that arrive while the thread is going to its newest no longer count on the "N new" pill. They are gone on to, as `toNewest` already promised. Before this, the made event's grey line left a "1 new" pill over its card.
- **D12.** The day is a `CalendarDay` with no time, sent as `day` (ISO date). The form fills its date from it and leaves the time empty.
- **D13.** Make it an event reuses the calendar icon. The card's hand icon is the board's, added as `AppIcons.hand`.

## Names added or changed

None in `docs/names.json`. The tables and server functions are Part A's.

## For the other parts

For Part E:

- **The + menu's Poll slot.** `lib/features/chat/chat_add_items.dart`, `chatAddItems`, has the marked line "Part E's slot: the Poll item, first in both rooms". Add the item there. `ChatBody._addButton` shows the + whenever the list isn't empty, so giving the event chat its Poll gives it its +. `ChatAddButton` and `ChatAddMenu` take any list of `ChatAddItem`.
- **The generic Close.** `ChatHeld.card` (the card drawn lifted, full width, and no Copy), `ChatHeld.onCloseCard`, `ChatHeldMessage(card:, onCloseCard:)` and `ChatHoldActions.onCloseCard` (the "Close" item, `chatHoldClose`) know nothing about headcounts. A poll's card passes its own close.
- **The card pieces**, in `lib/core/widgets/chat_card/`:
  - `ChatCardFrame`: the hero card with the icon tile, "asker · time", the question, its detail line, rows and footer, dimmed when closed.
  - `ChatCardChoice`: a row with its label, bar, faces and count. It shows picked in plum, and is dimmed when not enabled. Motion 5 and 42 are built in.
  - `ChatCardFaces`: overlapping xs faces, with a new one popping in.
  - Their amounts are in `lib/core/theme/chat_card_amounts.dart`.
- **The card in the thread.** `ChatCard` (sealed, `lib/features/chat/chat_card.dart`) reads a message's `data` by kind. `ChatCardRow` is the thread row, and `ChatCardView` switches on the card. Add a poll case to each. `ChatMessageKind` has `headcount` and `event`; a card kind whose data can't be read shows as unknown.
- `ChatThreadView` takes a required `card` builder. Folded rows (`ChatCardRow.folded`) are drawn through `Unfold`.

Outside `lib/features/headcount/` and `lib/features/chat/`, this part touched:

- `lib/features/event_form/`: New event's `fromHeadcount`, the form's `maker`, `banner`, `day` and `onCantMake`, and `WhosItFor.offersGuestList`.
- `lib/features/events/`: `eventFields` moved out of the Supabase repository so `headcount_to_event` sends the same fields. `EventsProblem` gained `alreadyAnEvent`, `headcountClosed` and `nobodyIn`, added to each exhaustive switch.
- `lib/core/navigation/app_router.dart`: New event takes an `EventFromHeadcount` as its extra.
- `test/support/app_harness.dart`: `headcounts:`, defaulting to `FakeHeadcountRepository`.

New event now pops with `Navigator.pop` once a headcount's event is made, as its `PopScope` blocks `GoRouter.pop`.

## Known bugs and rough edges

- The event's card in the chat doesn't hear a cancel live. It shows as cancelled the next time it is read, such as when the chat opens.
- Every count on the goldens is out of the fakes' seven, not the boards' nine.
- The Ask sheet's golden has no keyboard. The board draws the phone's own.

## Done-when checks

- **8.** Ask who's free puts a headcount card in the crew chat (Motion 42); answering In, Maybe or Out fills your row, changes it and takes it back; a friend's answer lands live. **Passed** in widget tests on fakes: `ask_headcount_test.dart` ("Ask who's free asks with the question, and the card lands in the thread") and `headcount_card_test.dart` ("tapping a row answers, another changes it, and yours takes it back", "a friend's answer lands live"). Live on two phones: phone step 2.
- **9.** Make it an event opens the form filled in, and saving makes the event with the In people Going, the headcount closed, and the grey line and event card in the chat (Motion 43). **Passed** in `make_headcount_event_test.dart`: the filled form and banner, and sending through `headcount_to_event` with none through `create_event`. The test then checks the In people Going, the headcount closed, the toast, the line, the card and the fold. Who hosts is the server's (`headcount_to_event` makes the caller the creator). The fake does the same, so the plan's "its asker as host" and line 13's "whoever sends it hosts" are for Caleb to settle with Part A. Phone step 3.
- **10.** A second press from another phone makes no second event and says it's already an event. **Passed** in `make_headcount_event_test.dart` ("pressed again after another phone made it"): RD065 from the fake, no second event, and the toast. The repository test reads RD065 as `alreadyAnEvent`. Phone step 4.

## Phone steps

1. Sign in as Casey. Crew tab, then The Usuals' crew chat. Tap + beside the message box: a small menu with Ask who's free. Tap it, type "Lake day Saturday?", tap Day and pick a Saturday on the phone's own date screen, and tap Ask. The card unfolds at the bottom of the thread.
2. On a second phone, sign in as Riley and open the same crew chat. Tap In. On Casey's phone, within a few seconds, In's bar grows, Riley's face drops in, the count changes and "1 of 7 answered" follows. On Riley's phone, tap Maybe (the answer moves), then Maybe again (it is taken back).
3. On Riley's phone, tap In again, then Make it an event. The form opens with the name, the day, The Usuals, and "1 person said In…". Tap Send. The form closes back to the chat with a toast. The headcount folds away, then "You made Lake day Saturday? an event" and the event's card appear. Tap the card: the event opens, Riley Going.
4. On Casey's phone, before the card arrives (or with it held off by Airplane mode, then back on), tap Make it an event and Send. No second event appears on the Events tab, and the chat says "It's already an event."
5. As Casey, hold a headcount you asked: Close is offered. Close it: it reads Closed and its rows take no taps. Hold Riley's: Report, no Close or Delete.
6. Turn on Reduce Motion and repeat step 2: answers crossfade rather than grow or pop.
7. Airplane mode: the + and the card's rows are dimmed and take no taps.

## Checks

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean (1729 Dart files, 157 built boards).
- `flutter test test/features/headcount`: 29 passed.
- `flutter test test/features/chat test/features/event_form test/features/crew test/features/events`: 1220 passed, 4 skipped. The crew chat's empty-state test now expects Ask who's free, which Part C's test said was Part D's to add.
- `flutter test test/board_shots/board_shots_test.dart`: every golden passes. The goldens added are the twelve for the six boards above. The four Look changes below were remade on purpose.

## Look changes

- `V2CrewChat` and `DarkV2CrewChat`: the + button now sits left of the message box. Its board predates the + (`V2ChatAddMenu` draws it).
- `V2CrewChatEmpty` and `DarkV2CrewChatEmpty`: the + button, and the Ask who's free button under the words, as the board draws them.
