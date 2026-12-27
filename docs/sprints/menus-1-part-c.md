# Menus piece 1 · Part C · The side-by-side boxes

Built Dec 27, 2026 on `menus-1/tiles`, pull request 182 into `dev`. From `docs/sprints/menus-1-plan.md`, Part C. Cut from `dev` at 672fd95; it shares no file with Parts A and B and waits for neither.

The close folds this note into `docs/sprints/menus-1.md`.

## What was built

Builds line 4, from the boards Caleb approved on Dec 27, 2026 at 11:52 AM Central (card "Approve them"): `V2LookRepeats`, `V2LookRepeatsCustom`, `V2LookNew`, `V2LookTransfer`, their dark twins and `MotionTileLook`, on the canvas "Rounds · Events and RSVP".

- **The pick tile on a sheet** (`AppPickTile`, `TileInk.at`): resting is `surface` with the text boxes' 2px `fill` edge; picked is `plum`, its edge `plum` too. The edge is 2px throughout, so a tile never changes size. Transfer ownership and Secret Santa's Add a pair take it through `AppPersonTile`, which keeps its size, tick and face ring.
- **Repeats** (`RepeatTile`): at least `row-min` tall, `space-3` in all round, the words centred up and down. The tick ends the title's own row and keeps its room while hidden; the second line has the full width.
- **New event** (`NewEventWayTile`): `surface` with the same edge, at least `row-min` tall, `space-3` inside. A plain `icon-sm` icon in `text-muted` beside the title, with no circle behind it, and the words under them at the full width.
- **Custom's Every row** (`AppStepper` on a sheet): `surface` with the same edge, its buttons `fill`.

Motion 19 keeps its timings: the squeeze, the fade to plum, the tick's pop, a light haptic on each pick.

## What was left out, and why

- The pick tile's `pill` and `card` looks (Settings' reminder times, New circle's people), as the plan says. Their goldens didn't change.
- The event page's "Bringing anyone?" stepper. Its golden (`MvpEvent`) didn't change.

## Schema changes

None.

## Decisions made along the way

- **C1.** Part C also takes `lib/core/widgets/stepper/app_stepper.dart`, for its look on a sheet only. The plan's file list doesn't have it, but the approved `V2LookRepeatsCustom` draws the Every row in the new look. The coordinator's call at the hand-out, Dec 27; default, waiting on Caleb.
- **C2.** Only the Every row's ground, edge and button color changed. Its spacing is as it shipped: `tap-min` targets round the buttons, so the row's height and the gaps beside the number match the board, and the plus button sits `space-1` further in from the edge than the board draws it. Default, waiting on Caleb.
- **C3.** The tick keeps its room on every Repeats tile, picked or not, as the build notes say, so a pick never moves a title or makes it wrap. Default, waiting on Caleb.
- **C4.** When New event's title wraps, on a narrow phone or at a large text size, its icon stays centred beside the title's lines, as the board lays it out. Default, waiting on Caleb.
- **C5.** The plan was already committed by Part A (`menus-1/list`, 70920a4), unchanged, so this branch doesn't carry it.

## Names added or changed

None.

## For the other parts

- No file in common with A or B. The ten goldens below are this part's alone.
- `AppIconButton`'s `raised` look has no caller left now that the sheet's stepper uses `fill`. It isn't Part C's file, so it stays for `/prune`.
- `lib/core/widgets/tile/tile_tick.dart`'s comment still says the tick "pops into its corner". It isn't Part C's file; the tick itself is unchanged.
- For the close: `design/` still has the old boards for these five screens, and `design/INDEX.md` doesn't list the `V2Look` boards. All five have shipped, so their goldens decide the look.
- For the close, and Caleb's yes: three lines of the design rules still describe the old boxes, and `design/` is read-only, so they are unchanged. `design/system/components/SegmentedControl/README.md`, Tile grid: each tile is `bg` with the `outline` edge, and the picked one has "a check in the corner". `design/system/README.md`, Colour: a plain tile carries the `outline` edge, and a round stepper button is `raised`. The plan's "The design rules" table covers none of them.

## Known bugs and rough edges

None known.

## Done-when checks

- **3, the boxes match their boards.** Passed: all ten remade goldens were looked at, light and dark, and checked against the boards' own measurements and the build notes (the boards' pictures weren't laid over them). `test/core/widgets/tile_test.dart`, `stepper_test.dart`, `test/features/event_form/repeat_tile_test.dart` and the new `test/features/poll_form/new_event_way_tile_test.dart` check the ground, the 2px edge, the corners, the spacing and the icon's color.
- **4, every row does what it did, and a screen reader hears what it did.** Passed: the tests of the Repeats sheet, New event, Transfer ownership and Add a pair pass with no change to what they tap or hear.
- **5, holds on a small and a large phone and at the largest text.** Passed in tests, for each tile and each sheet. On a real phone: step 5 below.
- **7, changed goldens listed.** `MvpCreateRepeats`, `MvpCreateRepeatsCustom`, `MvpNew`, `MvpManageTransfer`, `MvpSantaPair` and their dark twins `DarkCreateRepeats`, `DarkCreateRepeatsCustom`, `DarkNew`, `DarkManageTransfer`, `DarkSantaPair`. No other golden changed.

## Phone steps

Signed in as someone who owns a group with a few members, once in light and once in dark.

1. Tap "+" on Home. New event's two boxes have a thin edge and no purple, each with a small icon beside its title. Tap "Set a date".
2. Tap Repeats. Six boxes, two to a row, white with a thin edge. Tap each: it fills plum with a tick beside its title, the last one empties, and no box changes size.
3. Tap Custom. The Days, Weeks, Months switch and the Every row open below. The Every row has the same thin edge, and plus and minus still change the number and the Repeats row behind.
4. Crew, the group's settings, Transfer ownership: tap a member. Their box fills plum with a tick and a ring round their face. In a Secret Santa you run, Add a pair: tap two people the same way.
5. Set the phone's text size to the largest and open Repeats and New event again. Nothing is cut off, and each sheet scrolls if it needs to.
6. On an event page, "Bringing anyone?" looks as it did before.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze` (Flutter 3.50.4, CI's): no issues.
- `flutter test`: the tests round these widgets and sheets and the board shots pass. The whole suite runs on the pull request.
- No database tests: nothing on the server changes.
