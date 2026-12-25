# Board shots: the app as the source for built screens

Once a screen is built and has shipped in a store release, the app is its source of truth, not its board (Caleb, Dec 12, 2026). Its board on the design canvas shows a screenshot of the real app in place of the mock, and a golden test in the repo guards how it looks. A board stays the source only for a screen not yet built, or built but not yet shipped.

## Two pictures, two jobs

| | Golden (for tests) | Canvas screenshot (for people) |
| --- | --- | --- |
| Made by | `flutter test` on Linux, in CI or a cloud thread | A 390x844-point iPhone simulator on Caleb's Mac (the 17e or 16e, the boards' own frame) |
| Lives in | `test/goldens/light/` and `test/goldens/dark/`, named by board | The board's feature canvas, "Rounds · <Feature>", with " · app" after its title |
| Font | Bricolage, with Roboto standing in for SF | SF, as on the phone |
| Updated | In the pull request that changes the screen | When the screen ships, with `/board-shots` |

One picture can't do both jobs. SF may only be used on Apple machines, so CI can't draw text as the phone does. And only Claude can edit the canvases, so CI can't put pictures on them.

## The parts

- `test/board_shots/`: the shot list. One file per sprint (`sprint_<nn>_<feature>_shots.dart`), one `BoardShot` per board: its light board, its dark one, and the steps that open the app on fakes in the state the board draws, with the boards' sample content (The Usuals, Sam, $30).
- `test/board_shots/board_shots_test.dart`: the golden test. It renders each shot as iPhone, light and dark, at 390x844, and compares it with `test/goldens/`. It runs on Linux only, since a Mac draws a few pixels differently. It compares pixel for pixel, so even a one-letter change fails it. A new Flutter that redraws an edge fails it too: make the goldens again in that pull request and say so under "Look changes".
- `test/board_shots/board_shots_display_font_test.dart`: the same for the few shots marked `displayFont` (the birthday greeting, `bday-1`), made with the app's display font loaded. Loaded in the main test it would also draw the wordmark on every other shot, whose goldens draw it as squares, so those shots are checked apart.
- `integration_test/board_shots_test.dart` and `test_driver/board_shots.dart`: the same shot list in the iPhone simulator. `scripts/board_shots.sh` runs it on a Mac and saves the pictures to `build/board_shots/light/` and `build/board_shots/dark/`.
- `docs/built-boards.json`: every board with goldens. `shipped` is the first store release with the screen (`v1.5.0`), or null. `canvas` is the feature canvas whose board is now its screenshot, or null.
- `scripts/check_board_shots.py`, in `check_all.py`: every listed board has its goldens and a shot, every golden and shot is listed, and no board is a screenshot before it shipped.

## When a screen is built

1. Build it from its board, as `/screen` says.
2. Add its shots to the sprint's file in `test/board_shots/` (a new file goes in `board_shots.dart`), and its entry to `docs/built-boards.json` with `shipped` null.
3. Make its goldens: `flutter test --update-goldens test/board_shots/board_shots_test.dart` (and `board_shots_display_font_test.dart` for a shot marked `displayFont`). Look at each picture before committing it.

## When a built screen changes

Start from the code and its goldens, not the board. The golden test fails until the goldens are updated on purpose. Every golden a pull request changes is listed under "Look changes" in its body, so Caleb sees the before and after in the diff. `/design-check` treats a changed golden that isn't listed as a must-fix.

## When it ships

After a release with the screen reaches the App Store or Google Play, a thread runs `/board-shots`: the screenshots on the Mac, each board's content on its feature canvas swapped for its screenshot, and `shipped` and `canvas` filled in. The board HTML in `design/` stays as it is, as history. The tests that read it (the contrast test and the boards index test) keep reading it.

## What keeps its mock

- Motion boards: a still can't show motion. They stay the source for curves and timing.
- Boards of the phone's own screens (date picker, share sheet, permission prompts). A test can't draw them.
- A board whose screen is only partly built, until all of it is.

## Which wins

For a board in `docs/built-boards.json` with `shipped` set, the app and its goldens decide how the screen looks. For every other board, `design/` decides, as before. Behaviour still comes from the build notes.
