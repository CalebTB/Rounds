# Menus piece 1 · Part B · The pickers

Built Dec 27, 2026 on `menus-1/pickers`, pull request 184 into `dev`. From `docs/sprints/menus-1-plan.md`, Part B.

It builds on Part A's branch, `menus-1/list`, at `0a23552` (the shared list, the ··· menus, the design rules; pull request 180), which was not merged when this was pushed. That branch carries `dev` with the photos (pull request 171) in it, so this one does too. Its pull request goes in after Part A's, and until then it shows Part A's changes too.

The close folds this note into `docs/sprints/menus-1.md`.

## What was built

Builds 3: the six pickers that drew their own light purple boxes now draw their rows with the shared list (`AppMenuList`, `AppMenuRow`). No board of their own: they follow `V2LookMenu` and Decided 2 to 7.

| What people see | What changed |
| --- | --- |
| Ways to pay, on a cost and on a birthday chip-in (`event_pay/pay_way_tiles.dart`) | One bordered list. The letter tile (V, C, Z) stays, on `bg` |
| Your groups and One-offs (`groups/selector/`) | A bordered list under each heading. Letter tiles, the ticket, the waiting count and the tick stay. A tap still turns the row `fill` (Motion 18), now inside the edge |
| Who's it for (`event_form/whos_it_for_row.dart`, `whos_it_for_sheet.dart`) | One bordered list, still one radio group. Marks and the tick stay |
| Make it a round (`one_offs/round/make_round_sheet.dart`) | A list of one row: the edge and no line. Its people icon is plain |
| Which event? (`expense_form/expense_event_row.dart`, `expense_event_sheet.dart`) | One bordered list, still one radio group. The date tile takes the `bg` ground it has on the Events tab. The circle at the end stays |
| Automatic nudges (`waiting/auto/auto_nudges_tile.dart`, `auto_nudges_sheet.dart`) | Two bordered lists: the three switches, and How often with its tick |

The row widgets keep their names (`GroupSelectorRow`, `OneOffSelectorRow`, `WhosItForRow`, `ExpenseEventRow`, `AutoNudgesTile`), so every test that finds them still does. Each now builds an `AppMenuRow`, and its parent wraps the rows in an `AppMenuList`.

## What was left out, and why

Nothing from Part B. "Start or join a group", under the group menu's lists, is a button and stays as it is.

## Schema changes

None.

## Decisions made along the way

- **B1, the pay letter is drawn as on "How do friends pay you back?"** (the plan, Decided 4): at least an `avatar-sm` square, `radius-xs`, on `bg`, in `body-strong`, and it grows with the text. Before, it was a fixed square in `label` on `surface`, which would vanish on the white sheet and stayed small at the largest text. That screen's tile is private to its file, so this is a second copy of it (see Known bugs).
- **B2, Make it a round's people icon is plain** (default, waiting on Caleb): 22 points in `text-muted`, with no box. It was an icon on a `surface` square, which is a plain icon in a box, not a colored mark (Decided 2). The sheet no longer borrows Who's it for's row.
- **B3, the date tile on Which event? keeps `space-2` above and below it** (default, waiting on Caleb). The tile is taller than a row's words, and the shared row pads only its words, so without this the tiles sat 2 points from each line. The rows are as tall as they were. For the lines to stay on each row's top edge with a mark this tall, Part A made the line's box as tall as the row (B6).
- **B4, Motion 18's fill is the row's whole ground,** from the edge's inside to its inside, fading in from nothing over `durationPress` on `ease-settle`. The row's content presses over it (Motion 11). The plan's Motions line says "now inside the group's edge".
- **B5, what a screen reader hears is kept exactly, oddities included.** Make it a round's one choice is still heard as one of a group, not selected, as it was when it borrowed Who's it for's row. A group's row still carries its "selected" on a node around the button. Done when 4 says to keep it; changing either is a separate call.
- **B6, Part A changed the shared row three times for this part,** on request, so no file outside Part B's was touched here: `wordsFit`, for Which event?, where a word wider than its line shrinks the line whole rather than break inside itself, as it did before; `disabled`, for a way to pay while offline, which is still heard as a button that is off (both in `8569e0b`); and the line on the row's top edge when what leads the row is taller than its words (`28aa9e7`).
- **B7, the parameters that placed corners are gone:** `first` and `last` on `WhosItForRow`, `ExpenseEventRow` and `AutoNudgesTile`, `count` on `GroupSelectorRow`, and `place` and `count` on `OneOffSelectorRow`. The list places the lines and the corners now.

## Names added or changed

None in `docs/names.json`. One new widget, `PickedRowGround`, in `group_selector_row.dart`: the ground Motion 18 fills, shared by the group's and the one-off's row.

## For the other parts

- **PR 171 (photos)** also changed the `V2RoundSheet` goldens, and merged into `dev` first. This branch has `dev` merged in and made the two again on top of it (the plan's table), so they show the photos' page behind the new sheet. The photo menus' goldens are Part A's, untouched here.
- **`DateTileState.raised`** (`lib/core/widgets/date_tile/date_tile.dart`, not this part's file) has no user in `lib/` now that Which event? uses `answered`. For the close, through `/prune`.
- **`photos-2` C** owns all of `lib/features/event_form/`: it starts after this merges (the plan).
- New sheets with choices use `AppMenuList` and `AppMenuRow` directly, as Make it a round does here.

## Known bugs and rough edges

- A row now ends `space-4` from the edge, where the old boxes ended `space-3` in, so a long title wraps a word sooner. At the largest text "Pay with Cash App" takes its second line one word earlier.
- The pay letter here and the one on the pay links screen (`pay_links_fields.dart`, not this part's file) are two private copies of the same tile (B1). One shared tile would be a later tidy.

## Done-when checks

- **2, same edge, lines and spacing; own marks, ticks, switches and words: passed.** `test/done_when/menus_1_pickers_test.dart`, group 2, on the eight boards: every row is in a list, each list has a line above every row but its first, and each picker keeps its marks, ticks and switches. Picking a group still turns its row `fill`. The 20 goldens below were looked at one by one.
- **4, every row does what it did, and a screen reader hears what it did: passed.** What a tap does: each picker's own tests, unchanged and passing. What is heard: the same file, group 4, compares each picker's rows with what was heard before the change, read from the app at `d4368f2` (label, role, flags and actions). The whole screen's tree was also compared before and after on all eight boards, and was the same.
- **5, small and large phone, largest text: passed.** The pickers' own sizes tests, unchanged: `group_selector_sizes_test`, `expense_form_sizes_test` (no word may break), `whos_it_for_test`, `auto_nudges_row_test`, `make_round_test`, `chip_in_small_phone_test`.
- **7, every changed golden is listed: passed,** below and in the pull request.

## Look changes

Each with its dark twin, in `test/goldens/light/` and `test/goldens/dark/`: `V2SelectorOpen`, `V2CostPay`, `V2BdayChipInPay`, `V2NudgeAuto`, `V2CircleWho`, `V2CreateWhoSheet`, `V2RoundSheet`, `MvpExpenseEvent` (dark: `DarkExpenseEvent`). And in `test/features/birthday/chip_in/goldens/`, light and dark: `bday_chip_in_pay` and `bday_chip_in_pay-largest`.

These are exactly the plan's list. No other golden changed.

## Phone steps

Sign in as Sam, in The Usuals. Do each once in light and once in dark.

1. Tap the group name at the top. "Your groups" is one bordered list with thin lines, no purple boxes. Tap another group: its row turns light purple for a moment, and the app switches.
2. New event, then Who's it for. One bordered list, the tick on the one picked. Pick a circle: the sheet closes and the row names it.
3. Money, Add expense, then Event. One bordered list, each date on a light tile, a filled circle on the one picked. Pick another: the row names it.
4. On an event where you owe a friend who has pay links, tap the Costs card. The ways to pay are one bordered list with their V, C and Z. Tap one: it opens the pay app. Turn on Airplane mode and open the sheet again: the ways don't respond.
5. On a birthday with a chip-in, Chip in: the same list.
6. As a host, on an event, Waiting on, then Automatic nudges. Two bordered lists. Flip a switch and pick another pace: each saves, and the tick moves.
7. Inside a finished one-off you hosted, Make it a round: one bordered row, with a plain people icon. Tap it: New group opens.
8. With the phone's text at its largest, open the group menu and Which event?: nothing is cut off.

## Checks

With Flutter 3.50.4, CI's version.

On the branch as pushed, with Part A's `0a23552` and `dev` (the photos) merged in:

- `python3 scripts/check_all.py`: clean, 276 built boards.
- `flutter analyze`: no issues.
- The golden tests for every board, the chip-in goldens, `test/done_when/menus_1_pickers_test.dart` (25 of 25) and Part A's `menu_list_test.dart`, with no picture made again: 615 pass.

Before that merge, on the branch with Part A's `28aa9e7`:

- Every test near the pickers (`test/done_when`, `test/core/widgets`, and the features' own: event form, expense form, groups, one-offs, waiting, event pay, chip-in): 1,496 pass.

And:

- The whole `flutter test`: left to the pull request's checks, which run it in eight parts. An earlier run here, before Part A's line fix, was stopped at 3,578 tests with none failed.
- No database tests: nothing on the server changes.
