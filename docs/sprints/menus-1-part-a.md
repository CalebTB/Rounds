# Menus piece 1 · Part A · The list and the ··· menus

Built Dec 27, 2026 on `menus-1/list`, cut from `dev` at `722feb5`, pull request 180 into `dev`. From `docs/sprints/menus-1-plan.md`, Part A. This branch's first commit brings that plan into the repo unchanged.

The close folds this note into `docs/sprints/menus-1.md`.

## What was built

Builds 1, 2 and 5, from `V2LookMenu` and `DarkV2LookMenu` on the canvas "Rounds · Events and RSVP", Planned page.

- **The shared list** (Builds 1), new in `lib/core/widgets/sheet/` and exported from `widgets.dart`:
  - `AppMenuList` (`app_menu_list.dart`) draws the group: the text field's edge, 2px `fill` and `radius-md`, with no ground and no shadow.
  - `AppMenuRow` (`app_menu_row.dart`) draws a row, at least `row-min` tall, `space-3` in at the start and `space-4` at the end. It takes a plain `icon` or a colored `mark`, a `title`, a second line (`detail`), and what sits at its end: `end`, part of the row (a tick, a count, or a switch on a row with no tap), or `endButton`, a button with its own tap.
  - `AppMenuRowButton` (`app_menu_row_button.dart`) is that button: an icon in `text-subtle` in a box at least `tap-min` wide and as tall as the row.
  - Every row but the first has a 1px `border` line above it, from where its words start to `space-4` short of the edge.
- **The ··· menus** (Builds 2): `AppSheetActions` keeps its name and how it is called, and draws its choices as rows of an `AppMenuList`. The ··· menu on an event for the host and for a guest, on a date poll and on a person follow with no change of their own. So do the open photo's menu and Add photos: pull request 171 merged into `dev` while this one was open, `dev` was merged into this branch, and their goldens were made again here, as the plan says for whichever goes in second.
- **The design rules** (Builds 5): the edits the plan lists to `design/system/components/Sheet/README.md` and `design/system/README.md`, and no others, in one commit that starts "Design:".

## What was left out, and why

- **The pickers and the side-by-side boxes** are Parts B and C.

## Schema changes

None.

## Decisions made along the way

- **A1** (default, waiting on Caleb): **the list is `AppMenuList`, its row `AppMenuRow`.** The plan names the piece Menus and leaves the widget's name open.
- **A2** (default): **the list's three amounts are in a new `lib/core/theme/menu_amounts.dart`,** exported from `theme.dart`: the 22 point icon, the 16 point icon of a button at a row's end, and how far that button reaches into the row's end padding. The plan's note for this part points there ("add one in `lib/core/theme/`").
- **A3** (default, waiting on Caleb): **words wrap, as the menus' words do today.** The board keeps each to one line and ends it in "…". Done when 5 says nothing is cut off at the largest text, so a row wraps unless it is given `titleMaxLines` or `detailMaxLines`, for someone's own words such as a place's name.
- **A4** (default): **a menu's label stays regular over a second line** (Decided 6), as "Block Riley" over its line is today. `AppMenuRow` on its own is bold where it has a second line, which is what the pickers need, and takes `strong` either way.
- **A5** (default): **the row draws its own line,** as the plan's note says, and it presses with the row, as a list row's line does. Beside a button at the row's end the line is in two parts that meet, one over the words and one over the button.
- **A6** (default): **the list tells its rows which is first the way a list group does** (`ListGroupPosition`). So an `UnfoldingList` as the list's one child folds a removed row away and closes up, and the new first row loses its line. `menu_list_test.dart` holds this for Motion 79.
- **A7** (default): **a choice that can't be picked now is `disabled`.** A way to pay has no tap while offline and a screen reader hears it as a disabled button today. A row with no `onTap` is words beside its own control, so the row takes `disabled` to tell the two apart. Nothing about its look changes, as today.
- **A8** (default, asked for by Part B): **`wordsFit` keeps a long word whole.** Which event? draws its title and line so a word wider than its line shrinks the text rather than break inside itself. The row does the same when given `wordsFit`, and wraps plainly without it, as the other menus and pickers do today.
- **A9** (default, found by Part B's review): **the line is on the row's top edge whatever leads the row.** Under a mark taller than the words, such as Which event?'s date, the line sat on the words' box, a few points low. The words' box is now as tall as the row (`menu_row_layout.dart`, a small layout of its own, so no row is measured twice). The four menus' goldens didn't change.
- **A10** (default): **the plan is the branch's first commit and the list its second,** `d4368f2`. That is the commit Decided 11 means.
- **A11** (Caleb, Dec 27, with the plan): the two design files are read-only without his yes. The edit hook still refuses them, so they were changed with a script and nothing else under `design/` was touched.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the other parts

- **Part B and `places-1` A** start from `d4368f2` or later; `8569e0b` has `disabled`, `wordsFit` and the button's own file, and the commit after the dev merges has the line under a tall mark (A9). A picker row is an `AppMenuRow` with its `mark`, `title`, `detail` and its tick or switch in `end`; a row that is one of a group to pick from passes `selected`, and one whose words a screen reader hears differently passes `semanticLabel`.
- **Part B, ways to pay:** a way with no tap, as offline, passes `disabled: true`, so it is still heard as a disabled button (A7). Which event? passes `wordsFit: true` (A8).
- **Part B, the group menu:** a row has no ground of its own. Motion 18's `fill` goes behind the `AppMenuRow`, inside the list, which clips it to the edge's corners.
- **`places-1` A:** the × is `AppMenuRowButton(icon: AppIcons.close, …)` in `endButton`. Put the rows in an `UnfoldingList`, each with a key, for Motion 79.
- **The close:** three comments still describe the old tiles, in files this part doesn't own: `lib/features/member/member_menu.dart`, `lib/features/event/event_host_menu.dart`, and the `outline` note in `design/tokens.json` (and so `lib/core/theme/generated/app_colors.dart`), which the plan leaves for now. `design/system/components/Sheet/preview.html` still draws the old tiles; the plan's yes doesn't cover it.
- Outside what this part owns: `lib/core/theme/menu_amounts.dart` and its export line in `lib/core/theme/theme.dart` (A2).

## Known bugs and rough edges

- The boards for `MvpEventMenu` and `MvpMemberMenu` on their canvases are screenshots of 1.6.0 and show the old tiles until the next `/board-shots` run after 2.0 ships.

## Done-when checks

1. **The menus match `V2LookMenu`, light and dark.** Passed for this part's four menus: `sheet_test.dart` and `menu_list_test.dart` check the edge, the lines, the spacing, the icon's size and color and the destructive row; the goldens below were looked at beside the board.
4. **Every row does what it did before, and a screen reader hears what it did before.** Passed: the event, member and poll tests that open each menu and tap its choices pass unchanged, and `sheet_test.dart` checks a choice is heard as a button by its label and second line.
5. **It holds on a small and a large phone and at the largest text size.** Passed: both tests run at 320 and 430 points wide at twice the text size, and `event_sizes_test.dart` and `member_sizes_test.dart` pass.
7. **Every changed golden is listed under "Look changes".** Passed: `MvpEventMenu`, `MvpMemberMenu`, `V2PhotoMenu`, `V2PhotoMenuOwn`, `V2PhotoMenuOther`, `V2PhotosAdd` and each one's dark twin, twelve pictures, and no other golden changed (all 546 board shots were run with photos merged in).

## Phone steps

1. Sign in as a host. Open an event and tap ···. The choices are one bordered list with thin lines between them, plain grey icons, and Cancel event in red at the bottom. Tap Copy invite link: it copies as before.
2. Open an event you were invited to and tap ···. The same look, with a guest's choices.
3. Open a date poll you started and tap ···. The same look.
4. Open a friend from Crew and tap ···. Block and Report each have their second line, in the same list.
5. Do steps 1 and 4 in dark mode, and step 1 once at the largest text size: nothing is cut off.

## Checks

On this branch, with Flutter 3.50.4 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/core/widgets test/features/member test/features/event test/features/poll test/features/one_offs test/features/event_pay`: 1,502 passed.
- A `reviewer` pass (`/design-check`) against the plan and the board's source: no must-fix. Its two should-fixes, the disabled choice (A7) and the button in its own file, are in.
- `flutter test test/board_shots/board_shots_test.dart`: 546 run with photos merged in. The twelve goldens above differed, were made again and pass; the other 534 were untouched.
- `flutter test test/features/photos`: passed, with the two widget tests, 360 in all.
