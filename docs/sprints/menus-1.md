# Menus piece 1 · One bordered list

Dates: Dec 27, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It ships with 2.0 (Decided 9).

Plan: `docs/sprints/menus-1-plan.md`, approved by Caleb on Dec 27, 2026 (11:43 AM Central, card "Approve it"), from his "Yes, everywhere" at 11:35 AM. Three parts, with no Join:

- Part A · The list and the ··· menus: [`menus-1-part-a.md`](menus-1-part-a.md) (`menus-1/list`, [PR 180](https://github.com/CalebTB/Rounds/pull/180), merged Dec 27, 1:46 PM Central)
- Part B · The pickers: [`menus-1-part-b.md`](menus-1-part-b.md) (`menus-1/pickers`, [PR 184](https://github.com/CalebTB/Rounds/pull/184), merged Dec 27, 1:58 PM Central)
- Part C · The side-by-side boxes: [`menus-1-part-c.md`](menus-1-part-c.md) (`menus-1/tiles`, [PR 182](https://github.com/CalebTB/Rounds/pull/182), merged Dec 27, 2:29 PM Central)

The close is on `menus-1/close`; phone steps in [`menus-1-phone-steps.md`](menus-1-phone-steps.md). Nothing has been run on a phone.

## What was built

Every menu and picker in the app dropped its light purple boxes for one look, from one shared piece of code. Nothing about what a choice does changed, and nothing about what a screen reader hears.

Boards: `V2LookMenu` and `DarkV2LookMenu` for the list, and `V2LookRepeats`, `V2LookRepeatsCustom`, `V2LookNew`, `V2LookTransfer`, their dark twins and `MotionTileLook` (Motion 19 redrawn, same timings) for the boxes, all on the canvas "Rounds · Events and RSVP", Planned page. The boxes' boards were approved by Caleb on Dec 27 at 11:52 AM Central (card "Approve them"), after his two canvas comments at 11:49 AM put the tick and the icon on the title's row. None of these boards is in `design/`: every screen this piece changed has already shipped, so its goldens decide its look (`docs/board-shots.md`).

**The shared list** (Part A, Builds 1), in `lib/core/widgets/sheet/`:

- `AppMenuList` draws the group: the text field's edge, 2px `fill` and `radius-md`, with no ground and no shadow.
- `AppMenuRow` draws a row, at least `row-min` tall, `space-3` in at the start and `space-4` at the end. It takes a plain `icon` or a colored `mark`, a `title`, a second line (`detail`), and what sits at its end: `end`, part of the row (a tick, a count, a switch), or `endButton`, a button with its own tap (`AppMenuRowButton`). Every row but the first has a 1px `border` line on its top edge, from where its words start to `space-4` short of the edge.
- Its three amounts are in `lib/core/theme/menu_amounts.dart`.

**The ··· menus** (Part A, Builds 2; `MvpEventMenu`, `MvpMemberMenu`, `V2PhotoMenu`, `V2PhotoMenuOwn`, `V2PhotoMenuOther`, `V2PhotosAdd`): `AppSheetActions` keeps its name and how it is called (Decided 10) and draws its choices as rows of the list. The ··· menu on an event for the host and for a guest, on a date poll and on a person, the open photo's menu and Add photos all follow with no change of their own.

**The pickers** (Part B, Builds 3), each now rows of the list with its own marks, ticks, switches and words kept:

| What people see | Boards | What changed |
| --- | --- | --- |
| Ways to pay, on a cost and on a birthday chip-in (`event_pay/pay_way_tiles.dart`) | `V2CostPay`, `V2BdayChipInPay` | One bordered list. The letter tile (V, C, Z) stays, on `bg` |
| Your groups and One-offs (`groups/selector/`) | `V2SelectorOpen` | A bordered list under each heading. A tap still turns the row `fill` (Motion 18), now inside the edge |
| Who's it for (`event_form/whos_it_for_row.dart`) | `V2CircleWho`, `V2CreateWhoSheet` | One bordered list, still one radio group |
| Make it a round (`one_offs/round/make_round_sheet.dart`) | `V2RoundSheet` | A list of one row: the edge and no line. Its people icon is plain |
| Which event? (`expense_form/expense_event_row.dart`) | `MvpExpenseEvent` | One bordered list, still one radio group. The date tile takes the `bg` ground it has on the Events tab |
| Automatic nudges (`waiting/auto/auto_nudges_tile.dart`) | `V2NudgeAuto` | Two bordered lists: the three switches, and How often with its tick |

**The side-by-side boxes** (Part C, Builds 4; `MvpCreateRepeats`, `MvpCreateRepeatsCustom`, `MvpNew`, `MvpManageTransfer`, `MvpSantaPair`):

- The pick tile on a sheet (`AppPickTile`, `TileInk.at`): resting is `surface` with the same 2px `fill` edge; picked is `plum`, its edge `plum` too, so a box never changes size. Transfer ownership and Secret Santa's Add a pair take it through `AppPersonTile`.
- Repeats (`RepeatTile`): the tick ends the title's own row and keeps its room while hidden.
- New event (`NewEventWayTile`): a plain small icon beside the title, with no circle behind it.
- Custom's Every row (`AppStepper` on a sheet): `surface` with the same edge, its buttons `fill`. The event page's "Bringing anyone?" stepper is unchanged.

**The design rules** (Part A, Builds 5): the edits the plan's table lists to `design/system/components/Sheet/README.md` and `design/system/README.md`, and no others, in one commit that starts "Design:" (`ef15461`).

**Also on the list, from `places-1` A** (PR 183): the Where sheet's recent places, each with an × of its own, which is the first new sheet built on the list. It is that piece's and closes with it.

**From the close** (no screen looks or behaves differently, and no golden changed):

- Six comments that still described stacked tiles now say rows in one bordered list: `lib/features/event/event_host_menu.dart`, `lib/features/event/event_member_menu.dart`, `lib/features/member/member_menu.dart`, `lib/core/widgets/tile/tile_tick.dart`, `lib/features/birthday/chip_in/chip_in_pay_body.dart` and `test/features/event/event_sizes_test.dart`.
- The rest of the design rules (Z2; Caleb's yes, Dec 27, 2:46 PM Central): four lines in `design/system/components/SegmentedControl/README.md` and `design/system/README.md`, and the Sheet's preview page, in one commit that starts "Design:".
- Two bits of code with no caller left are gone (Z3; the same yes): `AppIconButton`'s `raised` look and `DateTileState.raised`.

## What was left out, and why

- **The plan's "Not yet" list:** the chat's hold menu and its + menu, the phone's own menus, and tiles that aren't menus (bring list rows, the days in Start a poll, New circle's people, Settings' reminder times). The review found none of them touched.
- **The pick tile's `pill` and `card` looks** (Settings, New circle): left alone, as the plan says. Their goldens didn't change.
- **The `outline` note in `design/tokens.json`** still names "an action tile in a sheet". The plan leaves it, because `themes-1/engine` is changing that file; whoever next regenerates the theme for that branch drops the four words.
- **Board shots as screenshots** (`/board-shots`): the boards for the 19 changed screens on their canvases are pictures of 1.6.0 and show the old boxes until the run after 2.0 ships.

## Schema changes

None. No migration, no server function, nothing on staging or live.

## Decisions made along the way

The plan's Decided 1 to 11 stand. These are the parts' defaults, each waiting on Caleb unless it names him. The full wording is in each part note.

Part A:

- **A1.** The list is `AppMenuList` and its row `AppMenuRow`.
- **A2.** The list's three amounts are in a new `lib/core/theme/menu_amounts.dart`.
- **A3.** Words wrap, as the menus' words do today. The board keeps each to one line and ends it in "…". A row cuts short only when it is given `titleMaxLines` or `detailMaxLines`, for someone's own words such as a place's name.
- **A4.** A menu's label stays regular over a second line (Decided 6); a picker's is bold where it has one.
- **A5.** The row draws its own line, and the line presses with the row.
- **A6.** The list tells its rows which is first the way a list group does, so a removed row folds away and the next loses its line (Motion 79, for the Where sheet).
- **A7.** A choice that can't be picked now is `disabled`, so a way to pay while offline is still heard as a button that is off.
- **A8.** `wordsFit` keeps a long word whole (Which event?).
- **A9.** The line is on the row's top edge whatever leads the row, a tall date tile included (`menu_row_layout.dart`).
- **A10.** The plan is the branch's first commit and the list its second, `d4368f2`.
- **A11** (Caleb, Dec 27, with the plan). The two design files were changed by script, since the edit hook refuses them even with his yes.

Part B:

- **B1.** The pay letter is drawn as on "How do friends pay you back?" (Decided 4): on `bg`, in `body-strong`, and it grows with the text.
- **B2.** Make it a round's people icon is plain, with no box.
- **B3.** The date tile on Which event? keeps `space-2` above and below it, so the rows are as tall as they were.
- **B4.** Motion 18's fill is the row's whole ground, inside the group's edge.
- **B5.** What a screen reader hears is kept exactly, oddities included: Make it a round's one choice is still heard as one of a group, not selected.
- **B6.** Part A changed the shared row three times for this part, on request (`wordsFit`, `disabled`, the line under a tall mark).
- **B7.** The parameters that placed corners are gone from the picker rows; the list places lines and corners now.

Part C:

- **C1.** Part C also took `lib/core/widgets/stepper/app_stepper.dart`, for its look on a sheet only. The plan's file list doesn't have it; the approved `V2LookRepeatsCustom` draws the Every row in the new look.
- **C2.** The Every row's spacing is as it shipped, so its plus button sits `space-1` further in from the edge than the board draws it.
- **C3.** The tick keeps its room on every Repeats box, picked or not, so a pick never moves a title.
- **C4.** When New event's title wraps, its icon stays centred beside the title's lines.
- **C5.** The plan was already committed by Part A, so Part C's branch doesn't carry it.

The close:

- **Z1.** The close ran no access audit, as the plan says: nothing on the server changed.
- **Z2** (Caleb, Dec 27, 2:46 PM Central: "Yes, both" on the card "Approve the close's design rule edits and two unused code removals?"). Four design rule lines and the Sheet's preview page still described the old boxes, outside the plan's table. They were changed by script, as A11, and nothing else under `design/` was touched:

| File and line | Was | Is now |
| --- | --- | --- |
| `design/system/components/SegmentedControl/README.md`, Tile grid | "Each tile is `bg` on a `surface` sheet or card, `radius-md`, with the `outline` edge until it is picked, and a `body-strong` title and a `footnote` line in `text-muted`. The picked tile is `plum` with `on-plum` text, `on-plum-muted` for its second line and a check in the corner." | "On a sheet each tile is `surface` with the text field's edge, 2px `fill`, and `radius-md`, with a `body-strong` title and a `footnote` line in `text-muted`. The picked tile is `plum`, its edge too, with `on-plum` text, `on-plum-muted` for its second line and a check at the end of its title's row." |
| `design/system/README.md`, Colour, the `outline` rule | "a card, a list group, a plain tile, a control's track, a friend's chat bubble." | The same list, and after the rule's last sentence: "A sheet's choices and its tiles take the text field's 2px `fill` edge instead." |
| The same, Colour | "`outline` is the edge around a card or a tile." | "`outline` is the edge around a card or a tile on a screen." |
| The same, Colour | "The thumb of a segmented control, a round stepper button and the remove badge on a tile are `raised`" | "The thumb of a segmented control and the remove badge on a tile are `raised`", then: "A stepper's round buttons are `fill`." |
| `design/system/components/Sheet/preview.html` | Drew the choices as stacked boxes, each with its own edge and an icon on a small square | One group with the 2px `fill` edge, plain `text-muted` icons and a 1px `border` line between rows. Rendered light and dark and looked at beside `MvpEventMenu`'s golden |

- **Z3** (Caleb, the same card). Two removals, as `/prune` does them, each with no caller left in `lib/` after Parts B and C: `AppIconButton`'s `raised` look (`lib/core/widgets/button/app_icon_button.dart`) and `DateTileState.raised` (`lib/core/widgets/date_tile/date_tile.dart`). `test/core/widgets/stepper_test.dart` checked `!button.raised` twice; it now checks that each button's circle is painted `fill`, which is the same rule read off the screen. The `raised` color itself stays: tips and the segmented control's thumb use it.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. New widgets: `AppMenuList`, `AppMenuRow`, `AppMenuRowButton` (`lib/core/widgets/sheet/`) and `PickedRowGround` (`lib/features/groups/selector/group_selector_row.dart`). The picker rows keep their names (`GroupSelectorRow`, `OneOffSelectorRow`, `WhosItForRow`, `ExpenseEventRow`, `AutoNudgesTile`, `PayWayTiles`), though they draw rows now.

## Known bugs and rough edges

- **A long title wraps a word sooner.** A row ends `space-4` from the edge, where the old boxes ended `space-3` in. At the largest text "Pay with Cash App" takes its second line one word earlier.
- **The pay letter tile is drawn in three places:** `lib/features/event_pay/pay_way_tiles.dart` and `lib/features/pay_links/pay_links_fields.dart`, which match (B1), and `lib/features/money/pay_link_row.dart`, still a fixed square that shrinks its letter. One shared tile would be a later tidy.
- **Make it a round's one choice is heard as "not selected"** (B5), though it is a single action. Kept on purpose, since Done when 4 says a screen reader hears what it did.
- **`PayWayTiles` and `AutoNudgesTile` keep "tile" in their names.** A rename goes through `/change-name`, if Caleb wants it.
- **Borderline, for Caleb to judge on the phone** (none is a menu in a sheet, so Done when 6 holds): the split-between pills on Add expense, the chip-in's share tiles and Who hasn't tiles (two to a row, on pages), and the single `fill` note in Add to the bring list.
- The boards for the changed screens on their canvases show 1.6.0's look until the next `/board-shots` run.

## Done-when checks

"Passed" means in the tests on `dev`. No line has been run on a real phone.

1. **The menus in Builds 2 match `V2LookMenu`, light and dark.** Passed: `sheet_test.dart` and `menu_list_test.dart` check the edge, the lines, the spacing, the icon's size and color and the destructive row; the twelve goldens were looked at beside the board by Part A and again by the close's review. **Not run:** phone step 1.
2. **The pickers have the same edge, lines and spacing, and keep their own marks, ticks, switches and words.** Passed: `test/done_when/menus_1_pickers_test.dart`, group 2, on the eight boards, and the 20 goldens looked at one by one. **Not run:** phone step 2.
3. **The side-by-side boxes match their boards.** Passed: the ten goldens were checked against the boards' own measurements and build notes, and `tile_test.dart`, `stepper_test.dart`, `repeat_tile_test.dart` and `new_event_way_tile_test.dart` check the ground, the 2px edge, the corners, the spacing and the icon's color. The boards' pictures weren't laid over the goldens. **Not run:** phone step 3.
4. **Every row does what it did before, and a screen reader hears what it did before.** Passed: each menu's and picker's own tests pass unchanged; for the pickers, what is heard was compared with the app before the change, row by row and as a whole screen, and was the same. **Not run:** a real screen reader (phone step 6).
5. **All of it holds on a small and a large phone and at the largest text size.** Passed: the list's tests at 320 and 430 points wide at twice the text size, and each screen's own sizes tests. **Not run:** phone step 5.
6. **No sheet or menu in `lib/` stacks separate filled boxes any more, and the design rules say so.** Passed: the close's review swept every caller of `showAppSheet` and the group menu and found none. The Sheet rules say so since Part A, and the four other lines and the preview page since the close (Z2).
7. **Every changed golden is listed under "Look changes" in its pull request.** Passed: 12 in PR 180, 16 and the four chip-in goldens in PR 184, 10 in PR 182, each list checked against the pull request's files. The close changes none.

## Checks at the close

On `dev` at `2a19d94`, with all three pull requests in, Dec 27, 2026:

- `python3 scripts/check_all.py`: clean (names, references, 2,389 Dart files, release guards, push words, 276 built boards, the tour's nine stops). `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- Every board shot, here: 546 of 546 pass, with no picture made again.
- The tests round the piece, here: the shared widgets, the pickers' Done-when file, and the features' own (event form, date poll form, expense form, groups, one-offs, waiting, event pay, member, manage, Secret Santa, the chip-in): 2,194 of 2,194 pass.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests and "Migrations and access tests".
- No database tests and no access audit of its own: nothing on the server changes (the plan's Close).
- The review (`reviewer`) of the whole piece against the plan: nothing from "Not yet" is built, every Builds line is there, no file was changed by two parts, every changed golden has its entry in `docs/built-boards.json`, no hardcoded value, fixed size or Supabase call in the new code, and no tour stop's control moved. No must-fix. Its should-fixes were the out-of-date comments, fixed here, and the lists in Z2 and Z3.

On `menus-1/close`, with the comments, the design lines and the two removals: `check_all.py` and `flutter analyze` clean; the stepper, date tile, expense form and event sizes tests, which the removals and comments touch, pass (231), and no golden changed. GitHub runs the whole suite on the pull request.

**The tour.** No stop changes (the plan's "Tour:" line). The group stop points at the group name, not at its menu, and nothing this piece ships would beat a stop in `docs/tour-pick.md`.

## Where the next piece picks up

There is no `menus-2`. What follows from this one:

1. **New sheets and menus use the shared list,** never the old boxes: `AppMenuList` and `AppMenuRow` for choices, `AppPickTile` for side-by-side boxes. That covers `themes-1` C, `plus-1` B and C, `plus-2` A, `plus-3` B, `search-1` C and `places-1` B.
2. **`photos-2` Part C** can start as far as this piece goes: Parts B and C, which touched `lib/features/event_form/`, are merged.
3. **Caleb's phone steps** (`menus-1-phone-steps.md`), and the defaults that wait on him (`docs/handoff/open-questions.md`).
