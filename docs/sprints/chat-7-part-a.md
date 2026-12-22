# Chat piece 7 · Part A · Cards settle

Built Dec 21, 2026 on `chat-7/card-settle`, cut from `chat-7/groundwork` at `c62e579` (Part G), pull request 137 ("Chat 7 · Part A: cards settle") into `dev`. From `docs/sprints/chat-7-plan.md`, Part A.

The close folds this note into `docs/sprints/chat-7.md`.

## What was built

Builds 1 to 9, from Motion 51 (`MotionChatCardSettles`). The cards keep their own boards.

- **Read with the thread, and kept (Builds 1, 2, 3, 7).** `ChatRoomCards` (`lib/features/chat_cards/chat_room_cards.dart`) holds the cards of one open chat. `ChatThreadController` reads a page's cards with it (`readWith`) on opening, on older pages and on each read again, at most 50 ids a call. The page shows once its new cards are read, or after `LoadingTiming.quietFor`. The thread's provider holds the cards, so closing the chat lets them go. The headcount's event card is read and kept the same way.
- **Kept live.** `ChatCardController` now follows what the chat keeps, and still hears an answer, a vote or a cancel while its card is on screen. Of two reads, the one that started last shows. No read undoes your own answer while it saves.
- **The skeleton (Builds 4).** `LiveCardSkeleton` is laid out in the card's own layout (`LiveCardShell`, taken out of `LiveCardFrame`, which looks the same). `CardSettle` crossfades the words in. A card that isn't the skeleton's size, as a poll with fewer than four days, settles to its own in `durationBase`.
- **The new card (Builds 5, 9).** `ChatArrival` takes `risesAfter`: the room opens, then the card rises `durationFast` in. Under Reduce Motion the room is there at once and the card fades in.
- **Made by you (Builds 6).** `CardLandingClear` holds your card until its form has slid away. The message then glows as built.
- **Your place holds (Builds 5).** `ChatHeldRows` keeps the topmost row in view where it is when a card comes in under an older message while you read further up.
- **The grey line (Builds 8)** shows for an event the reader can't see, and for a card whose first read failed.

## What was left out, and why

Nothing from Builds 1 to 9.

## Schema changes

None.

## Decisions made along the way

All are defaults, waiting on Caleb.

- **A1.** A read of the thread reads the cards of every page showing again, not only the newest page's. Otherwise a card on an older page would keep a missed change until the chat is opened again. Only new cards make the page wait.
- **A2.** A card's change channel used to ask for a read each time it joined, so every scroll back read the card again. That first signal is now left out (`SupabaseChatCardsRepository.changes`); joining again after a lost connection still reads. A change in the moment between the read and the join shows with the next read.
- **A3.** The host's "3 haven't answered" row is read with the card and kept with it (`KeptHostRows`). It came in after the card and moved the chat, again on each scroll back.
- **A4.** With no connection, the phone's copy of a chat that has cards waits the 300 ms before it shows, then shows grey lines.
- **A5.** Only a card you made waits for a page over the chat to go. A friend's card comes in as it is heard.
- **A6.** A card that comes in under a message in view while you read further up pushes down what is under it. The message and what is over it stay.

## Names added or changed

No tables or server functions; `docs/names.json` is unchanged. No new strings. Dart: `ChatRoomCards`, `KeptChatCard`, `chatRoomCardsProvider`, `ChatCardKey`, `KeptHostRows`, `CardSettle`, `LiveCardSkeleton`, `LiveCardShell`, `CardLanding`, `CardLandingClear`, `ChatHeldRows`. `LiveCard` takes `room` in place of `crewChatGroupId`, and `chatCardProvider` is keyed by the chat and the event.

## For the other parts

Three files are outside the list in the plan, and none is Part B's: `lib/features/chat/chat_held_rows.dart` (new, for "your place holds"), `lib/core/theme/live_card_amounts.dart` (the skeleton's bar widths), and in `lib/features/chat_cards/`, the repository and its Supabase side (A2) with `live_card_frame.dart`.

## Known bugs and rough edges

- While a shorter poll takes over from its skeleton, the skeleton's lower edge is cut straight for the 200 ms it fades.
- At large text, or with a name or place long enough to wrap, a card is taller than its skeleton and settles to its size.

## Done-when checks

- **1.** Passed in tests, for a crew chat and an event chat: the first frame of the chat has its cards, with one read. A slow read shows the skeleton at the card's size, and nothing moves as the words come in.
- **2.** Passed in tests: scrolled away and back twice with one read in all; a friend's answer lands live.
- **3.** Passed in tests: the room opens, then the card rises; further up, every row in view stays put on each frame, and the pill counts it.
- **4.** Passed in tests for the wait, the landing and that the message takes its glow once. How the slide and the landing feel together is for the phone.
- **5.** Passed in tests: an event the reader can't see keeps its line, and a failed read shows the line after the quiet wait.
- **6.** Passed in tests: the headcount's event is there on the first frame, and Motion 43's tests still pass.
- **11, cards.** Passed in tests.
- **12.** The close's. The chat boards' goldens are unchanged; the skeletons hold at the largest text on the smallest phone.

## Phone steps

1. Sign in as Casey, open The Usuals' crew chat and make two or three events from the + menu (the seed has none there). Send enough messages to scroll, go back, and open the chat again. No grey line shows before a card, and the chat doesn't jump.
2. Scroll up past the cards and back. They are already there.
3. On a second phone, make an event from a message while the first watches the crew chat at the newest. Its room opens and the card rises in.
4. Do it again while the first phone is scrolled further up. Nothing it shows moves, and the pill says "1 new".
5. Make an event from the + menu. The form slides away, then the card lands. Make one from a held message: that message also glows once.
6. Turn on Reduce Motion and make another. The card takes its room at once and fades in.

## Checks

On this branch, Dec 21, 2026:

- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
- The chat, chat card, chat plan, chat suggestion and headcount tests: 584 passed. After the last change to one test file, its 18 passed again.
- The board shots with "Chat" in their name: 80 passed against their goldens as they are, light and dark.
- The full suite runs on GitHub.
- Not tested: A2 against a real Realtime channel. The tests' fake never had the signal it leaves out.
