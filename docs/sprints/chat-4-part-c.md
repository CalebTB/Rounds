# Chat piece 4 · Part C · Split it, Make an event, Start a date poll

Built Dec 15, 2026 on `chat-4/forms`. No pull request of its own: the Chat 4 join merges it onto `chat-4/actions` with G, A and B (`chat-4-6-together.md`). From `docs/sprints/chat-4-plan.md`, Part C, and G's note, `docs/sprints/chat-4-part-g.md`.

The close folds this note into `docs/sprints/chat-4.md`.

## What it is based on

- Cut from `chat-4/groundwork` at `a503d2e` (Part G).
- Then `dev` at `caaea44` merged in (PR 96, money-1, merged into `dev` on Dec 14 at about 11:15 PM Central). The plan said to cut from `money-1/event-costs`; that branch is now in `dev`, so this has money-1's Split the cost and its New event form as merged.
- The only conflict was the strings file, where both sides added at the end; both are kept.

## What was built

- **Builds 4, Split it** (`V2ExpenseFromChat`, `DarkV2ExpenseFromChat`). `StartSplit` (`lib/features/chat_plan/start_split.dart`) opens money-1's Split the cost through `AppRoutes.split`, as money-1's note says to. It fills in:
  - the banner quoting your message
  - what it was for and the total, from the reader
  - you first as the one who paid, then the group's members Going
  - "Going · 5" and "Split evenly among the people going." before the event's day ends, and "Who came · 4" with money-1's own line after it

  Splitting adds one cost through `MoneyRepository.addExpense`, exactly as money-1's split does, so `expense_new` goes out as usual.
- **Builds 5, Make an event** (`V2CreateFromChat`, `DarkV2CreateFromChat`). `StartEvent` opens New event with:
  - the banner
  - the name, the day and the time
  - Who's it for: the crew chat's group, or in an event's chat that event's group and circle

  With no day or time in the message, only the name is filled in ("Pick a day", "Add a time"). Sending calls `create_event` as usual, so whoever sends it hosts.
- **Builds 6, Start a date poll** (`V2PollFromChat`, `DarkV2PollFromChat`). `StartPoll` opens Find a date with the banner, the name, and the message's days as day tiles (up to the most a poll takes), with the line from the board under them. With no days, the tiles are empty. Sending calls `create_poll` as usual.
- **The line.** Once the thing is made, the form closes back to the chat with its id. Then `MadeMarker` (`made_marker.dart`) calls `mark_made_from_message`:
  - RD077 counts as done.
  - When the server can't be reached (or RD047), it tries again after 3 s, 10 s, 30 s, 1, 2 and 4 minutes (`MadeLineTiming`), inside the server's 10 minutes.
  - Any other refusal gives up: the thing stays made, with no line.

  The starter returns true once the thing is made, after the first try, so Part B can play Motion 45 then.
- **Builds 8, nothing without a tap.** Cancel or Android's back closes each form with nothing made and no line. What the message filled in doesn't count as a change, so Cancel doesn't ask about it.
- **`ready`** is true for all three, so the hold menu and piece 6's chips can offer them.

### Files

- **New, in `lib/features/chat_plan/`:**
  - `plan_audience.dart`: the chat's group and circle
  - `plan_reads.dart`: a one-off provider read, and cutting a name to its field's limit
  - `made_marker.dart`
- **The starters:** `start_split.dart`, `start_event.dart` and `start_poll.dart`, filled in.
- **The "from a message" starts:**
  - `split/split_from_message.dart`, read by `split_screen.dart`, `split_page.dart` and `split_people.dart`
  - `event_form/event_from_message.dart`, read by `new_event_screen.dart`; `event_form.dart` and `event_form_page.dart` take an opening time
  - `poll_form/poll_from_message.dart`, read by `start_poll_screen.dart`, `poll_form_page.dart` and `poll_form_view.dart`; `poll_form.dart` takes an opening name, days and time
- **Outside the files the plan named:**
  - `lib/core/navigation/app_router.dart`: one `extra` case each on the New event, Find a date and Split the cost routes, beside the headcount's.
  - `lib/core/theme/timing.dart`: `MadeLineTiming`, since `scripts/check_dart.py` takes no written duration outside it.
  - `test/features/chat_plan/chat_plan_seams_test.dart`: G's test that every starter is a stand-in now checks that Part C's three are ready, and leaves the bring sheet to Part B.
- **Strings**, five added at the end: `splitGoing`, `splitGoingAmong`, `splitNoteGoing`, `pollFormDaysFromMessage`, `pollFormNoDaysFromMessage`. No names added to `docs/names.json`.

## What was left out, and why

- **The hold menu,** which calls these starters, and the grey line's words and Motion 45. Those are Part B's. Until the join, nothing on screen opens these forms from a chat. The tests and the board shots call the starters directly.
- **The boards in `design/`.** Per the coordinator, Part B makes piece 4's "Design:" commit. Until it is joined, `scripts/check_board_shots.py` reports these six boards as not in `design/screens/`; the other checks are clean. Nothing else is missing.
- **An outbox that outlives the app.** The line's tries again run while the app runs. If the app is closed within those 8 minutes, the line isn't written, though the thing is made.

## Decisions made along the way

- **C1** (default): **Split it's people are the group's members Going**, before and after the event, you first as the one who paid, whatever you answered. It is the same list Add expense starts with. Money-1's "who came" list comes from the host's offer, and that offer exists only for the host, after the event, with no cost yet, so it can't serve a chat message.
- **C2** (default): **Make an event from a message naming several days** fills in the earliest. The person can pick another.
- **C3** (default): **Who's it for never offers just a guest list** from a message, as for a headcount. A one-off has no group, so its line could never go in the group's chat.
- **C4** (default): **no form opens** when the chat's event can't be read, is a one-off (for an event or a poll), is cancelled or still a date poll (for a split), or when Split it is held on someone else's message. The starter returns false. The hold menu (Part B) already hides those cases.
- **C5** (default): **the banner sits `space-2` under the top bar**, as the three boards draw it, so the fields start 4 points lower than on the forms opened the usual way. On the event form this applies only when opened from a message; the headcount's form is unchanged.
- **C6** (default): **the board's words for the line under Find a date's days.** That's "The days in the message are filled in. Add more if you like." or "Add two days or more to send it." The plan's Builds 6 says "Add the days to offer."; the board is more exact, and the count follows the poll's fewest days.
- **C7** (default): **a reader's name, total or note is cut to its field's limit** before the form opens (G5), read from the shared limits. When they can't be read, it isn't cut.

## Names added or changed

No tables or server functions. New Dart names: `StartSplit`, `StartEvent` and `StartPoll` (filled in), `MadeMarker`, `MadeLineTiming`, `PlanAudience`, `planAudienceOf`, `readOnce`, `cutTo`, `SplitFromMessage`, `EventFromMessage` and `PollFromMessage`.

## Known bugs and rough edges

- On the boards' Saturday, "Fri or Sat?" offers Saturday the 28th (today) and Friday the 4th. That's the reader's rule, "today counts if the time hasn't passed"; the board drew a Friday.
- If the line can't be written for 8 minutes, nothing says so. The thing is made and opens as usual from its own place.

## Done-when checks

- **Done when 3:** passed. `test/features/chat_plan/start_split_test.dart` checks:
  - the banner, Ice and drinks, $40.00, "Going · 5" before the event and "Who came · 4" after
  - one cost with Sam paying and the four Going
  - the line asked for with the cost's id
  - a friend's message, a crew chat and a cancelled event opening nothing
- **Done when 4:** passed. `start_event_test.dart` checks:
  - Leftovers lunch, Sun Nov 29 and 1:00 PM for The Usuals
  - the circle in an event's chat
  - "Same again next month?" filling the name only
  - the event made with Sam as host, and its line
- **Done when 5:** passed. `start_poll_test.dart` checks Game night with its two days, no days with the line, and the poll made in the event's group with its line.
- **Done when 8:** passed. Each of the three files has a Cancel test: nothing made, no line, and the starter returns false.
- **Done when 10 (app):** passed. New event, Find a date and Split the cost opened the usual ways are unchanged, and their suites pass. Every shipped golden passes unchanged.
- **The line's tries:** `made_marker_test.dart`.
- **Sizes:** each of the three forms is checked on the smallest and the largest phone at the largest text size.

## Phone steps

For the Chat 4 join, or Caleb's run on `chat-4-6/try`, once Part B's hold menu is in:

1. In an event chat, hold your own "I paid $40 for ice and drinks", then tap Split it. Check the banner, Ice and drinks, $40.00 and "Going · N". Split, and the cost shows on the event.
2. In the crew chat, hold a friend's "Leftovers lunch Sunday at 1?", then tap Make an event. It should show the coming Sunday at 1:00 PM for the group. Send, and you host the event.
3. Hold "Game night, Fri or Sat?", then tap Start a date poll. The two days are tiles. Send.
4. Open each again and tap Cancel. Nothing is made and no line appears.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `flutter analyze`: no issues.
- `flutter test test/features/chat_plan`: 101 passed.
- `flutter test test/features/event_form test/features/poll_form test/features/split test/features/headcount`: 472 passed.
- `flutter test test/features/chat test/core/navigation`: see the push report.
- `flutter test test/board_shots/board_shots_test.dart`: 334 passed. That's 6 new goldens; every existing one is unchanged.
- `python3 scripts/check_all.py`: names, refs, Dart, release guards and push words are clean. `check_board_shots` reports only the six boards not yet in `design/`, which Part B's "Design:" commit brings at the join.
- The full suite runs on GitHub CI once the join opens its pull request.
