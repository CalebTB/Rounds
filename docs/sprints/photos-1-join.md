# Photos 1 · The Join

The Join of `photos-1`, from the approved plan `docs/sprints/photos-plan.md`. Branch `photos-1/photos`, one pull request into `dev`: "Photos 1 · Event photos and the album". Dec 25 to 26, 2026.

## What was joined

- Part B `photos-1/event-photos`, Part C `photos-1/viewer` (its last head, with the real Save), Part D `photos-1/album` and Part E `photos-1/locked`, on top of `dev` with Part A in it (pull request 167). Only the renamed migrations are kept.
- Every part's block of words is kept in `lib/l10n/app_en.arb`, and `lib/l10n/generated/` was made again.
- Each part's note is unchanged: `photos-1-part-b.md` to `photos-1-part-e.md`.

## What the Join built

- **Board shots and goldens for the 38 photo screens** (`test/board_shots/photos_1_*_shots.dart`, `photo_shot_kit.dart`), listed in `docs/built-boards.json` under `photos-1`, not yet shipped. They draw Bonfire night in The Usuals with the three pictures the app bundles for the locked page.
- **The approved boards in `design/`**: the 43 boards of this piece with their dark twins and Motions 53, 54, 55, 56 and 60, copied from the Rounds · Photos canvas by script (Caleb's yes, Dec 25, 8:54 PM Central).
- **The status pill on the title's line** (Caleb, Dec 25, 8:26 PM Central): `PastEventHeading`, which past events and a one-off that is over share, and the Rounds+ pill on the locked card.
- **Motion 56's fade** on the shared photo tile: a picture fades in over its tile in `durationFast`.
- **Pull down on Crew and Group settings** reads the album again, and Group settings the pass.
- From the design check: the switch's ground reaches up to the folded bar, so no strip of photo shows between them; a sheet over the open photo dims with the dark scrim on a light phone; a photo waiting to upload shows its picture.

## Decided

All defaults, waiting on Caleb, unless they say otherwise.

- **J1: the older screens' shots draw a group that never had Rounds+.** The shared test photos (`FakeEventPhotos`) give every group Rounds+ by default, which put the switch, the album card and the album row on 38 shipped goldens. Their shots now pass `FakeEventPhotos.free()`, so those goldens stay as they shipped. The photo screens have their own.
- **J2: no event Photos route under the Money tab.** The Money tab has no event pages and `EventTab` has no Money place. Part D's tested default stands: from the album opened in Money, an event opens in the Events tab.
- **J3: the pill change is `PastEventHeading` and the locked card only.** The date poll's "Picking a day" pill gets its own small fix (the boards thread has it).
- **J4: a sheet's scrim is watched inside its opener's themes** (`lib/core/widgets/sheet/app_sheet_route.dart`). A screen that keeps its own theme, as the open photo keeps dark, gets that theme's scrim. An ordinary sheet still follows the phone from light to dark.
- **J5: a photo waiting its turn is made smaller ahead of it, one at a time** (`lib/features/photos/data/photo_uploads.dart`). Part A read a photo only when its turn came, which left waiting tiles blank, offline too. The phone still never holds more than one waiting photo at its full size. It keeps each one made smaller, about half a megabyte, until it is up: about 10 MB for twenty.
- **J6: only this piece's boards went into `design/`**, without the canvas's sample pictures: the boards name them as `./photo-<name>.jpg`. The boards for covers, the ask in the chat and the collage come with `photos-2`.
- **J7: `assets/photos/.gitkeep` is removed.** The folder has its three pictures.
- **J8: the boards' contrast test knows a photo tile.** The new boards draw a tile as a picture inside a box with `fill` behind it and on-plum for the marks over it. `test/theme/token_contrast_test.dart` read that as on-plum ink on `fill`. A mark sits on the photo's veil, never on `fill`, so the test now passes over a box whose first thing is a picture that covers it. Every other pair is held as before.

## Look changes

Added: 76 goldens, light and dark, for the 38 boards in `docs/built-boards.json` under `photos-1`.

Changed, all shipped screens:

| Golden | What changed |
| --- | --- |
| `MvpEventPast`, `DarkEventPast` | The Past pill sits after the title on its line. The Details and Photos switch is under the heading: a free group's past event has the locked Photos page. |
| `V2OneOffOver`, `DarkV2OneOffOver` | The Past pill sits after the title on its line. |
| `V2RoundSheet`, `DarkV2RoundSheet` | The same, on the past event behind the sheet. |

## Where the app differs from its boards

Left as built, for Caleb to see on the phone:

- The switch shows the upload ring on the Photos page too, and an empty ring while photos wait offline. The boards draw it from Details only.
- The rings fill by step, not by how much of a photo is up (Part B, B1).
- "Try again" on the page that didn't load is the shared button. Save turns to "Saved" on the button itself.
- The viewer's sheets carry the shared close button.
- The toast after a photo is removed, reported or gone shows the shared check; the board draws a picture.
- With Reduce Motion, the grid jumps when a removed photo's place closes; Motion 55 wants a crossfade.
- The goldens use three sample pictures where the boards use sixteen.

## For the close

- The phone steps in each part's note, A to E. The Join adds: a photo's menu over the open photo in light mode dims dark; add ten photos at once and see every waiting tile with its picture; pull down on Crew after adding photos and see the Album card change.
- `/board-shots` once the piece ships: `shipped` and `canvas` are null for the 38.
- The reviewer's notes not acted on: `event_pages_amounts.dart` keeps amounts in a feature folder and copies the server's limit of 300 as `eventHolds`; `photo_viewer_view.dart` is 647 lines; the Album card on Crew is a candidate stop at the next tour pick.
- The date poll's pill, on its own branch.

## Checks

On the Join's last head, Dec 25, 2026:

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 272 built boards, the tour's nine stops).
- `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze`: no issues.
- `flutter test`, the whole suite: 7,707 passed, 25 skipped, 1 failed. The one was the boards' contrast test, which read a photo tile on the new boards as on-plum ink on `fill` (J8). With J8 it passes, run again by itself with the docs tests: 98 passed.
- The database tests weren't run by the Join: it changes no migration and no SQL test. Part A ran them, and CI runs them on the pull request.
- `/design-check` by the reviewer, and every one of the 38 screens beside its board by eye.
