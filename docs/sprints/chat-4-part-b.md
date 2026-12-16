# Chat piece 4 · Part B · The hold menu, Add to bring list and the lines

Branch `chat-4/hold-menu`, cut from `chat-4/groundwork` (Part G, `a503d2e`). Built against G's fake server; Part A (`chat-4/server`) is not merged in. No pull request of its own: the Chat 4 join opens one into `dev`. Plan: `docs/sprints/chat-4-plan.md`, approved by Caleb on Dec 14, 2026, run side by side as `docs/sprints/chat-4-6-together.md` says.

## What was built

- **The Design commit for piece 4** (`49fe978`): the six light boards (`V2ChatHoldPlan`, `V2BringFromChat`, `V2ExpenseFromChat`, `V2CreateFromChat`, `V2PollFromChat`, `V2ChatMadeLines`), their six dark twins and `MotionChatPlanLands` (Motion 45, a grey line only, no card), copied from the Chat canvas into `design/`, and listed in `design/INDEX.md` under "Chat piece 4" and in `design/index.json`.
- **The words, icons and landings piece 6 shares** (`7114965`, a commit of its own so 6A could take it): the four action words, their four icons (`assets/icons/plan_*.svg`, `AppIcons.plan*`), `PlanActionLook` (an action's icon and words) and `PlanLandings` (which message just made something, so its line rises and the message glows once).
- **Builds 1, the plan group.** `PlanHold.offers` picks the actions for a held message: four on your own message in an event chat, three on a friend's (no Split it), two in the crew chat, no Add to bring list while the bring list is off, and none in a cancelled event's chat, offline, or on a card. Waiting and failed messages and grey lines are never held. `ChatHoldActions` draws them as their own group between Reply and Copy and Delete or Report, the groups split by a band of the fill colour, as the board has it.
- **Builds 3, Add to bring list.** `StartBring` opens `BringFromChatSheet` (Motion 10): the title, "From your message …" or "From Riley's message …", "What's needed" filled in from the plan reader, and on your own message the "I'm bringing it" switch, on unless you're already bringing something, when it reads "You're bringing rolls. Turn this on to swap." A friend's message has no switch and goes on open. Add calls `bring_from_message` and refreshes the bring list.
- **Builds 7, the grey lines.** `MadeLineText` reads what was made under its own access rules (`madeLineReadingProvider`: the bring list, the cost, the event or poll) and says it as V2ChatMadeLines does, the name underlined as a link into the tab under the chat. While it loads, or when it can't be read, the line names nothing and links nowhere ("Riley split a cost"). `chat_line_words.dart` gives those nameless words to the rest of the app.
- **Motion 45.** On your phone the new line rises in under its message (`MadeLineLand`) and the message glows once (`PlanLandGlow`, Motion 41's glow), scrolled into view. Friends' phones get the line as any message (Motion 21). Under Reduce Motion it is the fast crossfade and no glow.
- **Builds 8.** Backing out of the sheet makes nothing and writes no line.

## What was left out, and why

- Split it, Make an event and Start a date poll are Part C's (`chat-4/forms`). The plan group shows only actions whose form is ready (`PlanStarter.ready`), so on this branch alone only Add to bring list shows; after the join all four do. Tests and goldens draw the whole group (`planReadyProvider` set to all ready), so they match the joined app.
- The lines' push and badge are Part A's.

## Decisions made along the way

- **The bring sheet follows the board**, not Builds 3's wording, where they differ: a friend's message shows a note ("It goes on the list as open …") and no switch, rather than a switch that starts off.
- **The plan group shows only when it has something.** With nothing to offer, the menu is the one group it was before.
- **`startPlan` is shared with piece 6**: it reads the message, opens the form, and on success lands the line and refreshes the thread. 6A's chips call it too.
- **The line is one tap target**, the whole line, with no minimum height, so it keeps the board's look. Its link goes into the tab under the chat (`context.go`), as the headcount card's does, so Back returns to that tab, not the chat.
- **Names in a sentence are lower-cased** ("added chips"), unless the first word is all capitals ("BBQ sauce").
- **The hold menu scrolls its actions** when they don't fit (`chat_hold_layout.dart`), keeping a row of the message in sight. With seven actions, the smallest phone at the largest text overflowed. It changes nothing on any golden.
- **No new bring repository method.** The plan expected one; the sheet reads who is bringing what from the list it already loads, so `lib/features/bring/` is untouched.
- Files touched beyond those the plan names, all hold menu plumbing or tests: `chat_held_message.dart` and `chat_hold_route.dart` (passing the plan group), `chat_hold_layout.dart` (above), `test/features/chat/chat_test_kit.dart` (`planReady` and extra overrides), `test/support/fake_chat_plan_repository.dart` (a bring list behind `bring_from_message`), `chat_hold_sizes_test.dart` (now also reaches the plan actions), and G's seams test, whose "every action is a stand-in" now leaves out Add to bring list. Part C changed the same test for its three; the join keeps both, so it checks all four are ready.

## Look changes

The hold menu in an event chat now has the plan group, so these shipped goldens moved (event chat, bring list off: Split it, Make an event and Start a date poll on your own message, the last two on a friend's):

- `MvpChatMenu` / `DarkChatMenu`
- `MvpChatMenuOwn` / `DarkChatMenuOwn`
- `V2ChatHold` / `DarkV2ChatHold`
- `V2ChatHoldOwn` / `DarkV2ChatHoldOwn`

New goldens: `V2ChatHoldPlan`, `V2BringFromChat`, `V2ChatMadeLines` and their dark twins (`test/board_shots/chat_4_plan_shots.dart`, listed in `docs/built-boards.json` as `chat-4`).

## Names added or changed

No tables or server functions. Strings: `chatPlanBring`, `chatPlanSplit`, `chatPlanEvent`, `chatPlanPoll`, `chatBring*` (the sheet), `chatPlanGone`, and `chatMade*` (the lines and their nameless forms).

## Done-when checks

| Line | Test |
| --- | --- |
| 1 | `test/features/chat_plan/plan_hold_test.dart`, "Done when 1" |
| 2 | same file, "Done when 2" (chips claimed, rolls swapped, ice open, a refusal) |
| 7 | `plan_hold_test.dart` "Done when 7" (under its message, opens the bring list), `plan_lines_test.dart` (each kind's words, nameless, opens the event, Motion 45 once) |
| 8 | `plan_hold_test.dart`, "Done when 8" |

## Phone steps

For the join's simulator run, with A, B and C joined: hold your own message in Friendsgiving's chat and check the four actions; Add to bring list from "I'll bring chips", watch the line rise and the message glow once; tap "chips" and land on the bring list; turn on Reduce Motion and do it again (a crossfade, no glow); on a second phone, the line arrives like a message.

## Checks

- `flutter analyze`: no issues.
- `flutter test test/features/chat test/features/chat_plan test/board_shots/board_shots_test.dart`: 698 passed.
- `python3 scripts/check_all.py`: clean (162 built boards).
- The full suite runs on GitHub with the join's pull request.
