# Chat piece 7 · Smoother chat moments

Dates: Dec 21 to 23, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. 1.6.0 carries it: both parts merged before release prep started (Caleb, Dec 21).

Plan: `docs/sprints/chat-7-plan.md`, approved by Caleb on Dec 21, 2026 (6:59 PM Central). Two parts built side by side, each its own pull request into `dev`, both merged Dec 23:

- Part G · Groundwork: the plan and the two motion boards (`chat-7/groundwork`, `c62e579`, no pull request of its own)
- Part A · Cards settle: [`chat-7-part-a.md`](chat-7-part-a.md) (`chat-7/card-settle`, [PR 137](https://github.com/CalebTB/Rounds/pull/137))
- Part B · Line pages: [`chat-7-part-b.md`](chat-7-part-b.md) (`chat-7/line-pages`, [PR 136](https://github.com/CalebTB/Rounds/pull/136))

Both parts were walked together on an iPhone 17e simulator on Caleb's Mac on Dec 22, the friends' side faked through the local server; Caleb tried the line pages there and said it's good (Dec 23). The close is on `chat-7/close`; phone steps in [`chat-7-phone-steps.md`](chat-7-phone-steps.md).

## What was built

No new screens. The cards, the bring list and the cost page keep their boards.

**Motion 51 · A card settles into the chat** (`MotionChatCardSettles`, Part A, Builds 1 to 9), in crew chats and event chats:

- **Cards are read with the messages** (Builds 1, 2, 7) and the page shows once they are in, waiting at most 300 ms (`LoadingTiming.quietFor`). No grey line shows first. The headcount's event card is read the same way.
- **Kept while the chat is open** (Builds 3). A card scrolled away and back is already drawn. Closing the chat lets the cards go.
- **A skeleton at the card's size** (Builds 4) for a card still on its way; its words crossfade in.
- **A new card rises into its own room** (Builds 5). Further up the thread your place holds, and the pill counts it.
- **A card you made waits for its form to slide away** (Builds 6), then lands, and its message glows once.
- **The grey line stays** (Builds 8) for someone who can't see the event, and for a card that couldn't be read.
- **Reduce Motion** (Builds 9): the room is there at once and the card fades in.

**Motion 52 · A grey line opens its page over the chat** (`MotionChatLineOpens`, Part B, Builds 10 to 16), in event chats:

- **The bring list and a cost slide in over the chat** (Builds 10, 11, 14), with no tab bar, their back reading "Chat". Back, or the edge swipe, returns to the same place with the draft kept (Builds 12), from an event chat over a crew chat too.
- **The bring item glows once** and comes into view if it was off screen (Builds 13). A cost doesn't glow (B5).
- **Reduce Motion** (Builds 15): the pages crossfade, with no glow. Everywhere else opens as before (Builds 16).

## What was left out, and why

- **The glow on a cost's page,** part of the plan's Builds 13 and Done when 8. Caleb took it out on Dec 22 after trying it (B5). The motion board still draws it.
- **Motion 50,** a card growing into its event with the keyboard up: as built is fine (Caleb, Dec 19).
- The rest of the plan's "Not yet": cards for bring items or costs, crew chat lines opening over the chat, and reading every card in a chat up front.

## Schema changes

None. No migration, no server function.

## Decisions made along the way

**Caleb's**

- Motions 51 and 52 as proposed, Motion 50 not taken (Dec 19). Motion 52 replaces his Dec 15 call that the bring list opens under Home.
- **B5.** Only the bring list glows (Dec 22).

**Defaults, waiting on Caleb**

- **A1.** Reading the thread again reads the cards of every page showing, not only the newest page's.
- **A2.** A card no longer reads itself again just because its live channel joined. Joining again after a lost connection still reads. A change in the moment between the read and the join shows with the next read.
- **A3.** The host's "3 haven't answered" row is read with its card and kept with it.
- **A4.** With no connection, a saved chat that has cards shows 300 ms later, with grey lines.
- **A5.** Only a card you made waits for the form to go. A friend's comes in as it is heard.
- **A6.** A card that comes in under a message in view, while you read further up, pushes down what is under it.
- **B1.** The cost's path is `expense/<cost>`, not the plan's example `cost/<cost>`, so deleting a cost closes its page over the chat too.
- **B2.** An event's or date poll's grey line, seen only when its card couldn't be read, keeps its link to the tab.
- **B3.** The ring is drawn behind the list, because a bring row clips itself while it lands.
- **B4.** Nudge on a cost you paid, opened from the chat, still leaves for Owed to you in the Money tab.

## Names added or changed

No tables, server functions, screens, tabs or strings; `docs/names.json` is unchanged. The Dart names are in the part notes. The ones later chat work meets first: `ChatRoomCards` (the open chat's cards), `ChatHeldRows` (keeps the reader's place), `CardLandingClear`, `overEventChat` and `OpenedGlow`.

## Look changes

None. No golden changed in either pull request, or in the close.

## Known bugs and rough edges

From this piece:

- **The bring list could open out of date** (the close's review): the open chat kept the list its grey line read, so what a friend claimed since still looked free. Fixed in PR 141 (Caleb, Dec 23: before 1.6.0), which reads it again as it opens. It also stops Add to bring list giving up your claim unasked.
- **A bring item far down the list** scrolls into view while the page is still sliding in. In the open questions.
- An answer that lands in the moment between a card's read and its live channel joining shows with the next read, not at once (A2).
- After a chat was opened with no connection, its grey lines turn into cards in one frame when the connection is back, and the chat can jump.
- Your own reaction, given in the 300 ms while a page waits for a new card, can vanish until the next read. The race was there before; the wait makes it a little longer.
- A poll with fewer than four days, large text or a long name settles from its skeleton to its size; the skeleton's lower edge is cut straight for 200 ms.

Found beside it, from before this piece:

- **"Split it" missed people** who answered Going while the event chat was open (simulator, Dec 22; Chat piece 4). Fixed in PR 141, which reads who is going again before it opens.
- **A headcount's row carries its event's id** to every group member, so someone outside the event's circle could learn that an event was made, never its name, day or people (the close's access audit; Chat piece 2). The app shows them nothing.

## Checks at the close

On `dev` at `2e54f03`, with both parts in it, Dec 23, 2026:

- **GitHub's full run on that commit is green:** every app test in its eight parts, the Edge Function tests, the database tests, the Android build and the repo checks.
- **Locally:** `python3 scripts/check_all.py` clean, `flutter analyze` with no issues, all 104 database test files passed on a scratch Postgres, and the chat, headcount, bring list, cost and board shot tests: 1,147 passed.
- **Access audit:** nothing to fix, though the piece has no migration. `chat_card_events` gives nothing away about an event the caller can't see, in a mixed batch or over 50 ids, checked as all seven test people and signed out. The bring list and cost pages rest on the server's rules, not on the grey line hiding its link. The one migration since the last audit (`20261220040000_birthday_plan_move_year.sql`, PR 133) is sound. Live Realtime delivery was not tested.
- **Review** of both parts against the plan and boards: no must-fix, nothing from "Not yet" built, no conflict between the parts, no golden changed, and no tour stop touched. Its one should-fix is the bring list above.

## Done-when checks

"Passed" means in the tests on `dev`. Lines 1 to 4, 7 to 9 and 11 were also walked on a simulator on Dec 22 and 23. No line has been run on real phones.

1. **Passed** in `test/features/chat_cards/card_settles_test.dart`, for a crew chat and an event chat, with a slow read too. **Not run:** phone step 1.
2. **Passed** in `card_settles_test.dart` and `chat_room_cards_test.dart`: one read in all, and a friend's answer lands live on the fake. **Not run:** the real Realtime channel on two phones, which this piece changed (phone step 2).
3. **Passed** in `card_settles_test.dart`. **Not run:** phone step 3.
4. **Passed** in `card_settles_test.dart`. **Not run:** phone step 4.
5. **Passed** in `card_settles_test.dart`, and in `chat_card_events_test.sql` for who sees what. **Not run:** phone step 8.
6. **Passed** in `card_settles_test.dart` and Motion 43's own tests. **Not run:** phone step 1.4.
7. **Passed** in `test/features/chat_plan/line_pages_test.dart`. **Not run:** phone step 5.
8. **Passed, as changed by Caleb on Dec 22** (B5): the cost slides in with "Chat" as its back and doesn't glow, in `line_pages_test.dart`. **Not run:** phone step 5.4.
9. **Passed** in `line_pages_test.dart`. **Not run:** phone steps 5 and 6.
10. **Passed** in `line_pages_test.dart` and the event page's, pushes' and bell's own tests. **Not run:** phone step 7.
11. **Passed** in both files. **Not run:** a real iPhone (phone step 9).
12. **Passed** for the smallest and largest phone and the largest text, and every golden matches unchanged, light and dark. **Not run:** real phones (phone step 10).

## Where the next piece picks up

Chat has no piece planned after this one. `docs/HANDOFF.md` has the next three tasks for 1.6.0.
