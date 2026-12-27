# Menus piece 1 · One bordered list · the plan

**Approved by Caleb on Dec 27, 2026** (card "Approve it", 11:43 AM Central), with the Decided list as written and the edits under "The design rules".

Written on Dec 27, 2026, in the thread "Plan the new menu look", from Caleb's calls that day. Every place below was read in `dev` at 722feb56 and checked against its golden where it has one.

**Caleb's words, Dec 27 (Central)**

| When | What he said |
| --- | --- |
| 11:07 AM | "ive always didnt like this the most [...] is ther a way to make this look a little more modern, maybe its the coloring of the slioght purple" |
| 11:19 AM | "option c is pretty good, mix of option a in it with the addition of the vborder" |
| 11:35 AM | Card "Use this new look in all the app's menus?": **Yes, everywhere** |

## The piece

**Goal:** every menu and picker in the app drops the light purple boxes for the new look, from one shared piece of code.

**The look**, as drawn in `V2LookMenu` and its dark twin on [Events and RSVP](https://claude.ai/artifact/W7Fe6U77vGeaH5gf1M9W8F#page-planned):

- One group with the text boxes' edge: 2px `fill`, `radius-md`. No fill and no shadow.
- Rows at least `row-min` tall, `space-3` in at the start and `space-4` at the end.
- Plain icons in `text-muted`, as wide as `icon-md`, with no box behind them. The destructive row keeps its icon and words in `danger`, last.
- A 1px `border` line between rows, from where the words start to `space-4` short of the edge. None above the first row or under the last.

**Needs first:** nothing for Parts A and B. Part C needs its boards.

**Builds**

1. **The shared list.** One widget draws the edge, the lines and the rows. It takes a row's icon or mark, title, second line, and what sits at its end: nothing, a tick, a switch, or a button with its own tap.
2. **The menus that already share a piece** (`AppSheetActions`): the ··· menu on an event for the host, the same menu for a guest, the ··· menu on a date poll, and the ··· menu on a person. The open photo's menu and Add photos, in PR 171, follow with no change of their own.
3. **The pickers that draw the boxes themselves,** moved onto the shared list:

| What people see | File |
| --- | --- |
| Ways to pay: You owe Jordan, and a birthday chip-in | `event_pay/pay_way_tiles.dart` |
| Your groups and One-offs, from the group name at the top | `groups/selector/group_selector_row.dart`, `one_off_selector_row.dart` |
| Who's it for, on New event | `event_form/whos_it_for_row.dart` |
| Make it a round | `one_offs/round/make_round_sheet.dart` (it borrows Who's it for's row) |
| Which event?, on Add expense | `expense_form/expense_event_row.dart` |
| Automatic nudges: the switches and How often | `waiting/auto/auto_nudges_tile.dart` |

4. **The side-by-side boxes,** which have the same light purple and which no board shows in the new look yet: Repeats, New event ("Set a date", "Poll the group"), Transfer ownership, and Secret Santa's Add a pair. Drawn first, then built.
5. **The design rules** say the opposite today, so they change with the code (see "The design rules" below).

**Tables:** none. No migration, and nothing new in `docs/names.json`.

**Motions:** none new. A row presses as it does today (Motion 11). Picking a group still turns its row `fill` (Motion 18), now inside the group's edge. The side-by-side boxes still fill plum when picked (Motion 19).

**Tour:** no change. The tour's group stop points at the group name at the top, not at its menu.

**Not yet**

- The chat's hold menu and its + menu. They float over the chat, have no purple boxes, and already use thin lines.
- iPhone's own menus and Android's month menu.
- Tiles that aren't menus: bring list rows on an event, the days in Start a poll, New circle's people, Settings' reminder times.
- The Where sheet. `places-1` builds it, with this list.

**Done when**

1. The menus in Builds 2 match `V2LookMenu`, light and dark.
2. The pickers in Builds 3 have the same edge, lines and spacing, and keep their own marks, ticks, switches and words.
3. The side-by-side boxes in Builds 4 match their boards.
4. Every row does what it did before, and a screen reader hears what it did before.
5. All of it holds on a small and a large phone and at the largest text size, with nothing cut off.
6. No sheet or menu in `lib/` stacks separate filled boxes any more, and the design rules say so.
7. Every changed golden is listed under "Look changes" in its pull request.

## Decided

Defaults unless a name is beside them. Caleb can change any of them.

1. **Every menu changes** (Caleb, Dec 27).
2. **Colored marks stay:** a group's letter, a circle's mark, the one-off ticket, and the date on Which event?. They say which one it is. Only plain icons lose their box.
3. **The date on Which event?** takes the light ground it has on the Events tab, because its white one would vanish on the white sheet.
4. **Ways to pay keep the small letter tile** (V, C, Z), drawn as it is on "How do friends pay you back?", where it already sits inside a bordered box.
5. **Ticks, circles and switches stay as they are.** A picked row gets no fill.
6. **Titles keep their weight:** regular in the ··· menus, bold where there is a second line.
7. **A single choice** (Make it a round) is a group of one row, with the edge and no line.
8. **The side-by-side boxes stay two to a row.** They lose the light purple and take the same 2px edge, and the picked one still fills plum. This is what gets drawn for Caleb to approve before Part C.
9. **It ships with 2.0.** No hotfix for 1.6.
10. **`AppSheetActions` keeps its name and how it is called,** so no menu that uses it has to change, PR 171's included.
11. **`menus-1` Part A builds the shared list, and `places-1` Part A reuses it.** Part A pushes the list as its first commit, and `places-1` A starts from that commit. Neither waits for the other's pull request.

## The design rules

`design/` is read-only. **Approving this plan says yes to these edits and no others,** made by Part A in one commit that starts "Design:".

| File | Today | Becomes |
| --- | --- | --- |
| `design/system/components/Sheet/README.md`, Content | "action tiles, a form, or a short message with buttons" | "a list of choices, a form, or a short message with buttons" |
| The same, Action tile and Stack corners | One box per choice, `bg` with the `outline` edge, `space-1` apart, each icon on a `surface` tile | "**Choices**: one group with the text field's edge, 2px `fill` and `radius-md`, with no ground and no shadow. Each row is at least `row-min` tall, with a plain icon in `text-muted`, a `body` label and an optional `footnote` line. A 1px `border` hairline separates rows, from where the words start to `space-4` short of the edge." |
| The same, Destructive action | "the last tile" | "the last row" |
| The same, Rules | "Choices in a sheet are action tiles, each with its own outline. Don't stack them as rows split by a hairline." | "Choices in a sheet are rows in one bordered group, split by a hairline. Don't stack them as separate filled boxes." |
| `design/system/README.md`, Colour | The `outline` rule lists "an action tile in a sheet", and later "a choice in a sheet" | Both are taken out |
| `design/system/README.md`, Shape and depth | "`border` between rows inside a list group" | "`border` between rows inside a list group or a sheet's choices" |

One note inside `design/tokens.json` also names the action tile. It stays, because `themes-1/engine` is changing that file and the words change nothing on screen.

## Parts

| Part | What it builds | Branch | Starts after | Files it owns | Done when lines |
| --- | --- | --- | --- | --- | --- |
| A | The shared list, the ··· menus, the design rules. Own pull request | `menus-1/list` | this plan approved | `lib/core/widgets/sheet/app_sheet_actions.dart`; the shared list, new, beside it; its export in `lib/core/widgets/widgets.dart`; `test/core/widgets/sheet_test.dart` and the list's own test; the two design files above; this plan, committed as `docs/sprints/menus-1-plan.md` | 1, 4, 5, 7 |
| B | The pickers. Own pull request | `menus-1/pickers` | A's first commit pushed | `lib/features/event_pay/pay_way_tiles.dart`; `lib/features/groups/selector/` (`group_selector_menu.dart`, `group_selector_row.dart`, `one_off_selector_row.dart`); `lib/features/event_form/` (`whos_it_for_sheet.dart`, `whos_it_for_row.dart`); `lib/features/one_offs/round/make_round_sheet.dart`; `lib/features/expense_form/` (`expense_event_sheet.dart`, `expense_event_row.dart`); `lib/features/waiting/auto/` (`auto_nudges_sheet.dart`, `auto_nudges_tile.dart`) | 2, 4, 5, 7 |
| C | The side-by-side boxes. Own pull request | `menus-1/tiles` | its boards approved | `lib/core/widgets/tile/app_pick_tile.dart`, `app_person_tile.dart`; `lib/features/event_form/repeat_tile.dart`; `lib/features/poll_form/new_event_way_tile.dart` | 3, 4, 5, 7 |
| Close | Checks on everything together, phone steps, the note, the hand-off | `menus-1/close` | A, B and C merged | `docs/HANDOFF.md`, `docs/handoff/`, the piece's note and phone steps in `docs/sprints/` | all, on `dev` |

A part changes only its own files, their tests, the goldens listed below, and its part note, `docs/sprints/menus-1-part-<letter>.md`. A and B run side by side once A's first commit is up, and B's pull request goes in after A's. C shares no file with either.

### Part A · The list and the ··· menus

- **Boards:** `V2LookMenu` and `DarkV2LookMenu`, read from the canvas. The top half of that board is a picture of the app; only the sheet is new.
- **Goldens that change:** `MvpEventMenu`, `MvpMemberMenu`. With PR 171 in `dev`, also `V2PhotoMenu`, `V2PhotoMenuOwn`, `V2PhotoMenuOther` and `V2PhotosAdd`. Each has a dark twin.
- **Gives the others:** the list, and a row whose end can be a button with its own tap. The Where sheet's × needs that, and a row must be able to close up when it is removed (Motion 79).
- **Notes:**
  - The board's icon is 22 points in an `icon-md` box. Use an existing amount or add one in `lib/core/theme/`, never a number in the widget.
  - `RowHairline` starts its line after an `avatar-sm` and runs to the edge. These rows have leads of other widths and stop `space-4` short, so the list places its own line.
  - The test "choices are outlined tiles: md outside, xs where they meet" checks the old look. Replace it with checks of the new one: the edge, the lines, the corners, the icon's color.

### Part B · The pickers

- **Goldens that change:** `V2SelectorOpen`, `V2CostPay`, `V2BdayChipInPay`, `V2NudgeAuto`, `V2CircleWho`, `V2CreateWhoSheet`, `V2RoundSheet`, `MvpExpenseEvent`, each with its dark twin, and `bday_chip_in_pay` with its largest text one in `test/features/birthday/chip_in/goldens/`.
- **Notes:**
  - These follow `V2LookMenu` and Decided 2 to 7, with no board of their own. If one looks wrong in the new look, stop and show it.
  - The words, order, ticks and what a screen reader hears stay. Who's it for and Which event? stay one radio group each.
  - Long names wrap or cut short exactly as each does today.

### Part C · The side-by-side boxes

- **Boards to draw first,** light and dark, for Caleb's yes: Repeats with one picked, New event's two choices, and Transfer ownership with one picked. Add a pair uses the same tile as Transfer ownership.
- **Goldens that change:** `MvpCreateRepeats`, `MvpCreateRepeatsCustom`, `MvpNew`, `MvpManageTransfer`, `MvpSantaPair`, each with its dark twin.
- **Leaves alone:** the pick tile's `pill` and `card` looks, which Settings and New circle use.

### Close

One thread: the full checks on `dev`, a `reviewer` pass against this plan, a search for any stack of filled boxes left, the phone steps, the note and the hand-off. No access audit, because nothing on the server changes.

**Phone steps:** open each menu and picker once in light and once in dark, tap one choice in each, and open the ··· menu on an event at the largest text size.

## What else is touching these files

Checked Dec 27 against every open branch from 2.0.

| Work | Where it meets this | What to do |
| --- | --- | --- |
| PR 171, photos (open) | Its photo menu and Add photos use `AppSheetActions`. It and Part B both change the `V2RoundSheet` goldens | No code clash. Merge PR 171 first if it's ready. Whichever goes in second makes its goldens again |
| PR 175, search on the server; `act-1` branches; `themes-1/engine` | No file in common | Run side by side |
| `plus-1/nine-groups`, `limits-1/emoji-test` | No file in common | Run side by side |
| `limits-1` G (being built, not pushed when checked) | By its plan, no file in common | Run side by side |
| `limits-1` C (next) | It owns `lib/features/poll_form/`, where `new_event_way_tile.dart` lives | Part C takes that one file, and `limits-1` C leaves it |
| `places-1` A (ready to go out) | It draws the Where sheet with the shared list | It starts from Part A's first commit (Decided 11) |
| `photos-2` C (not started) | It owns all of `lib/features/event_form/` | Merge B and C before it starts |
| `themes-1` C, `plus-1` B and C, `plus-2` A, `plus-3` B, `search-1` B (not started) | New sheets with choices in them | Use the shared list, never the old boxes |
