# Chat piece 1 · Part D · The hold menu and reactions

Built Dec 13, 2026 on `chat-1/tools`, pull request 85 into `dev`. From `docs/sprints/chat-1-plan.md`, Part D. Built on the one branch with the rest of the piece (Caleb, Dec 13).

The close folds this note into `docs/sprints/chat-1.md`.

## What was built

Builds lines 1 to 7 on the phone.

- **Hold menu** (`chat_hold_menu.dart`, `chat_hold_route.dart`, `chat_hold_timing.dart`, `chat_hold_actions.dart`, `chat_held_message.dart`): holding a text message lifts it, dims and blurs the chat, and shows the six reactions above and Reply, Copy, and Report or Delete below (Motion 38, medium haptic). Delete and Report open the confirmations already built. A grey line or an unknown kind gets no menu.
- **Rounds reactions** (`chat_reaction_art.dart`): the six drawn with a CustomPainter in the theme's colours, never emoji.
- **Reaction row** (`chat_reaction_row.dart`): dimmed and inert offline.
- **Badges** (`chat_reaction_badges.dart`): on the bubble's corner, yours tinted, a count from 2, "9+" past 9 (Motion 39, light haptic).
- **Double tap** gives Like; nothing offline, nothing if your Like is already there.
- **Who reacted** (`chat_who_reacted_sheet.dart`): opens from a badge, grouped by reaction, you first; tapping your row takes it back.
- **Failure**: a refused reaction rolls back and shows "Couldn't save your reaction…" with Retry (`chat_reacting.dart`).
- **Removed**: the phone's menu (`chat_message_menu.dart`, `chat_menu_items.dart`, `chat_menu_controller.dart`) and its tests, as the plan lists. The Delete and Report confirmations stay; their tests moved to `chat_hold_menu_test.dart`.
- **Board shots** `test/board_shots/chat_1_reactions_shots.dart`, goldens for V2ChatHold, V2ChatHoldOwn, V2ChatReactions and V2ChatWhoReacted, light and dark, and their rows in `docs/built-boards.json`.

## Look changes

These shipped goldens now show the hold menu, the same picture as V2ChatHold and V2ChatHoldOwn:

- `test/goldens/light/MvpChatMenu.png`
- `test/goldens/light/MvpChatMenuOwn.png`
- `test/goldens/dark/DarkChatMenu.png`
- `test/goldens/dark/DarkChatMenuOwn.png`

On Dec 13 these four and V2ChatHold, V2ChatHoldOwn (light and dark) were remade again when the hold began lifting the message in place.

## Where the build differs from a board

- A count past 9 reads "9+", as the plan says; V2ChatReactions draws "12".
- Who reacted is the app's shared sheet (surface panel, headline title, close button); the board has a `bg` panel, title-2 and no close. Its filters say "Like" and "Love", the plan's names, where the board says "Thumbs up" and "Heart".
- Delete and Report reuse the existing `trash` and `flag` icons.
- The held message lifts where it sits in the chat, not mid-screen as V2ChatHold and V2ChatHoldOwn draw it (Caleb, Dec 13, after testing: "i want it to lift from the message itself"). Near the top or bottom it moves only as far as the reactions and menu need, and a very long message scrolls inside its bubble (`chat_hold_layout.dart`). Its goldens were remade (see Look changes).

## Decisions made along the way

- **D1.** Sizes 30 (hold row) and 16 (badges), and the menu's other board numbers, have no token. They sit in `lib/core/theme/chat_reaction_amounts.dart`, beside `ComponentAmounts`, never in a widget. 24 is `icon-md`. If they become tokens on the canvas, only that file changes.
- **D2.** Badges go in the order each reaction was first given (as V2ChatReactions and Motion 39 show), not hold-row order.
- **D3.** Who reacted follows the thread's reactions as they change instead of reading `whoReacted` again, and closes when none are left.
- **D4.** Every reaction change you make gets the light haptic.
- **D5.** The hold lifts the message in place (Caleb, Dec 13), commit fe0ef30.

## For Part E

`ChatBody.onReply(ChatMessage)` in `chat_body.dart` is empty; the hold menu calls it after it closes. Part E fills it in.

## Known bugs and rough edges

- A message that gains badges near the bottom grows its row, which nudges the rows above it a little.
- Not tested: right-to-left, the blur on a real phone, the phone's own long-press timing.
- Blocked people's reactions rest on the server's rules (Part B's tests).

## Done-when checks

- **Lines 1, 2, 3, 5, 6: passed in tests** (`chat_hold_menu_test.dart`, `chat_reacting_test.dart`, `chat_reaction_badges_test.dart`, `chat_who_reacted_test.dart`, `chat_hold_motion_test.dart`, `chat_hold_sizes_test.dart`) and the goldens. On phones at the close.

## Checks

- `flutter analyze`: clean. `python3 scripts/check_all.py`: clean.
- `flutter test test/features/chat`: passed. Chat board shots: 30 passed. The full suites run on GitHub (Caleb, Dec 13).
