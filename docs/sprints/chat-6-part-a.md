# Chat piece 6 · Part A · The chips

Built Dec 15, 2026 on `chat-6/chips`, from `docs/sprints/chat-6-plan.md`, Part A, and `docs/sprints/chat-4-6-together.md`. No pull request of its own: the Chat 6 join merges it onto `chat-6/suggest` with Part B and G, and opens "Chat 6 · Suggestions" into `dev`.

The close folds this note into `docs/sprints/chat-6.md`.

## What's on the branch

- `a503d2e` G's groundwork (the branch was cut there).
- `7114965` **Part 4B's shared commit, unchanged**: the four plan actions' icons and words (`planBring`, `planSplit`, `planEvent`, `planPoll`; `chatPlanBring`, `chatPlanSplit`, `chatPlanEvent`, `chatPlanPoll`), `PlanActionLook` and `PlanLandings`. 4B cut it from G for both of us, so `chat-4/hold-menu` and this branch hold the very same commit and the joins see one change.
- The "Design:" commit for piece 6: the three boards (`V2ChatSuggest`, `V2ChatSuggestMore`, `V2ChatCardWaiting`), their dark twins and Motion 44 (`MotionChatSuggest`), copied unchanged from the Chat canvas at version `1797310167-97c9`, listed in `design/INDEX.md` and `design/index.json` under "Chat piece 6". The coordinator gave this part that commit, Part B's board included.
- This part's build.

## What was built

Builds 1 to 5, and Motion 44.

- **`SuggestSlot`** (`lib/features/chat_suggest/suggest_slot.dart`, G's slot, filled in). It sits under every message of yours. A message offers chips only when its slot saw it waiting to send and then sent: on the phone that sent it, while the chat stays open. Once sent and your newest, the plan reader reads it once, and the chips rise. Using one opens its form; once the form says something was made, it calls `PlanLandings.land` (Motion 45, 4B's) and that chip goes. Not now, or your next message sending, clears them all for good.
- **`suggestedActions`** (`suggest_actions.dart`): which chips a reading gives. Add to bring list in an event's chat with the bring list on; Split it in an event's chat; Start a date poll for two or more days; Make it an event for one. Only actions whose form is built. At most two (`mostSuggestions`), in the order the message says them.
- **`SuggestOffer`** (`suggest_offer.dart`): what a message offered and what became of it (seen waiting, read, used, cleared). Kept in the thread on screen only; nothing is stored or sent.
- **`SuggestChipRow`**, **`SuggestChip`**, **`SuggestNotNow`** (`suggest_chip_row.dart`, `suggest_chip.dart`): the chips as V2ChatSuggest draws them, on the end edge, wrapping at large text. A screen reader hears one group, "Suggestions, only you see these".
- **`SuggestStarts`** (`suggest_starts.dart`): the chips' way into `PlanStarter`, behind an interface (`suggestStartsProvider`), so tests and board shots can offer chips before pieces 4's forms are joined.
- **Motion 44**: the chips wait `durationFast` for the message to settle, their row opens over `durationBase` (`Unfold`), then they rise `space-2` over `durationFast` (`RiseIn`). Not now fades them over `durationFast` while the row folds. With Reduce Motion they crossfade in place. Presses are Motion 11's (`Pressable`).
- **Words:** `chatSuggestEvent` ("Make it an event"), `chatSuggestNotNow`, `chatSuggestOnlyYou`. The other three chips use 4B's words.
- **Amounts:** `ChatSuggestAmounts` (`lib/core/theme/chat_suggest_amounts.dart`): the chip's 16 pt icon, Not now's 14 pt ×, and the gap above the chips.

## What was left out, and why

- The host's "haven't answered" row (Builds 6, Done when 5 and 6) is Part B's.
- On this branch alone no chip shows on a phone: every starter is still G's stub, not `ready`. They show once 4B and 4C are joined. The tests and goldens use `FakeSuggestStarts` with every action ready.
- `V2ChatSuggestMore`'s "One used" state needs 4B's grey line under the message, so its golden is the "Two suggestions" state; the one-used behaviour is covered by a widget test.

## Schema changes

None.

## Decisions made along the way

Defaults, waiting on Caleb.

- **A1. "Sent from this phone" is a message its slot saw waiting to send.** A real send always shows its waiting bubble for at least a frame. Reopening the chat, another phone of yours, and a friend's phone never show chips.
- **A2. A chip goes once its form makes something.** Backing out of the form leaves it. Using the last one folds the row as Not now does.
- **A3. Chips clear once your next message has sent,** when it becomes your newest. Typed offline, the old chips stay until it goes.
- **A4. One set of icons.** The chips draw 4B's stroke-2 icons at 16 pt. The board draws them at stroke 2.2; a second set for 0.2 of a stroke didn't seem worth it.
- **A5. The gap above the chips is the screen board's** (`space-1` ÷ 2, as between the bubble and its time). Motion 44's board adds `space-1` more inside the opening row.
- **A6. Not now fades the chips while their row folds** (`Unfold`), so the thread moves once and never jumps. The motion board fades them, then drops the row.
- **A7. The order is where each was said:** an amount at its figure, bringing at its verb, days at the first one named. It reads the message as the plan reader does.
- **A8. The bring list's switch is read when the message is read** (`eventDetailProvider`, already loaded by the chat).
- **A9. `ChatSuggestAmounts` is imported directly,** not exported from `theme.dart`, so this part doesn't touch a file pieces 4 and 5 add to.

## Names added or changed

No tables or server functions. New Dart names: `SuggestStarts`, `PlanStarterStarts`, `suggestStartsProvider`, `suggestedActions`, `mostSuggestions`, `SuggestOffer`, `SuggestChipRow`, `suggestLabel`, `SuggestChip`, `SuggestNotNow`, `ChatSuggestAmounts`. `SuggestSlot` kept G's constructor.

## For the other parts

- **Join (Chat 6).** This branch already holds 4B's `7114965`; it merges cleanly with `chat-4/hold-menu`. `design/INDEX.md` and `design/index.json` gain a "Chat piece 6" section after "Chat piece 2"; keep both sides if the other pieces' Design commits add theirs there too. `app_en.arb` gains three strings right after `@chatPlanPoll`.
- **Part B (6B).** Your board, `V2ChatCardWaiting` and its dark twin, is already in `design/` here; you don't need a Design commit.

## Known bugs and rough edges

- The thread is a lazy list: scroll far enough up that your newest message is dropped from the tree, and its chips are forgotten.
- The reader is English only (G), so chips are too (plan, "Not yet").

## Done-when checks

- **Done when 1:** passed. `suggest_chips_test.dart`: each of the board's four messages offers its chip under Sam's message; Jordan's message, and Sam's sent before the chat opened, offer none.
- **Done when 2:** passed. Two chips in the message's order; using one leaves the other and lands the plan; backing out keeps it; Not now clears both; another message clears them and offers its own.
- **Done when 3:** passed for the chips' side. A chip opens its action through the same `PlanStarter` as the hold menu, with the message and its reading; a second tap while it's open opens nothing. The forms and their lines are 4B's and 4C's.
- **Done when 4:** passed. No chip for a message with no plan, while it's still sending, with the bring list off, for a form not built yet; and `suggest_actions_test.dart` checks the crew chat never offers Add to bring list or Split it.
- **Done when 7 (chips):** light and dark goldens for `V2ChatSuggest` and `V2ChatSuggestMore`; `suggest_motion_test.dart` checks Motion 44's timing, Not now's fade, Reduce Motion, and two chips on the smallest and largest phones at the largest text.

## Phone steps

For the join's or close's run, with pieces 4 and 5 joined, in Friendsgiving's chat (bring list on):

1. Send "I'll bring chips". A chip, Add to bring list, rises under it with an ×. On a friend's phone the message has no chip.
2. Send "Grabbed ice and drinks, $40. I'll bring chips too". Split it, then Add to bring list. Tap Add to bring list, add it: that chip goes, Split it stays.
3. Tap ×: Split it fades away. Send "Game night, Fri or Sat?" (Start a date poll), then "Leftovers lunch Sunday at 1?" (Make it an event): each clears the one before.
4. Close and reopen the chat: no chips.
5. In the crew chat, "Dinner Friday? I'll bring chips, $20" offers only Make it an event.
6. With Reduce Motion on, the chip fades in without rising.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean (names, refs, 1793 Dart files, release guards, push words, 161 built boards).
- `flutter analyze`: no issues.
- `flutter test test/features/chat test/features/chat_plan test/features/chat_suggest test/board_shots/board_shots_test.dart`: 708 passed. Every existing golden is unchanged; four new ones.
- The full suite runs on GitHub CI.
