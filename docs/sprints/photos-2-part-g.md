# Photos piece 2 · Part G · Groundwork

Built Dec 27, 2026 on `photos-2/more`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-2`, "Shared groundwork". Cut from `dev` at `2a19d94`, with `photos-1` merged and closed in it. No pull request: Parts A, B and C start from this branch's head, and the Join's pull request, "Photos 2 · More from the photos", carries it into `dev`.

The close folds this note into the piece's own note.

## What was built

No screen and no server piece. The small set of things Parts A, B and C would otherwise each add to the same files, and the piece's boards.

- **The cover's two stand-ins,** with their names agreed, in `lib/features/photos/cover/`. Part C fills them in:
  - `EventCoverPicture(eventId)` in `event_cover_picture.dart`: an event's cover, filling whatever box it is given from its middle. Empty for now.
  - `pickEventCover(context, eventId: …)` in `pick_event_cover.dart`: what every place that sets a cover calls. Does nothing for now.
- **One icon,** `AppIcons.star`, for the photo that is the cover (the boards V2PhotoMenuCover, V2PhotoMenuCovered and V2EventMenuPast on the "Rounds · Photos" canvas).
- **The first word of each part's strings,** at the end of `lib/l10n/app_en.arb`, so three threads add to three different places: `photosAskTitle` (A), `collageTitle` (B), `eventCoverTitle` (C). `lib/l10n/generated/` is made again.
- **The boards, in `design/`,** in a second commit, on Caleb's yes of Dec 27, 2026 ("Copy them now", on a card): the 45 `photos-2` screens in `design/screens/light/`, their 45 dark twins in `design/screens/dark/`, and Motions 57, 58, 59, 61 and 62 in `design/motion/`. Copied by script from the "Rounds · Photos" canvas, byte for byte, with no board opened in an editor. `design/INDEX.md` has them under "Photos piece 2 · More from the photos", each with the part that builds it, and `design/index.json` lists them under the piece `photos-2`. The boards' sample pictures weren't copied, as with `photos-1`.

Every file this part touched:

| File | Why |
| --- | --- |
| `lib/features/photos/cover/event_cover_picture.dart`, `pick_event_cover.dart` | New: the stand-ins |
| `lib/core/widgets/icons/app_icons.dart`, `assets/icons/star.svg` | The star |
| `lib/l10n/app_en.arb`, `lib/l10n/generated/` | Three words |
| `design/screens/light/`, `design/screens/dark/`, `design/motion/` | New: 95 board files, copied |
| `design/INDEX.md`, `design/index.json` | The boards listed |
| `docs/sprints/photos-2-part-g.md` | This note |

## What was left out, and why

- **Most of the plan's groundwork list, because `photos-1` Part A already built it for both pieces:** the packages (`image`, `gal`), the collage's route and empty screen (`AppRoutes.collage`, `CollageScreen`), the shared tile and grids in `lib/features/photos/shared/`, `PhotoAmounts.chatCardColumns` for the ask's row of four, and `AppIcons.collage`. This part adds no package and no route.
- **A server piece.** The plan puts none first. A and C each bring one migration, C's dated after A's. The draft of the cover's server work stays in the project's files for Part C.
- **The three layout marks under a collage** (Grid, Big one, Prints on V2CollageGrid). They are small pictures of each layout, taller than they are wide, not icons: Part B draws them.
- **Placing the cover anywhere.** That is all of Part C.

## Schema changes

None.

## Decisions made along the way

G1 and G2 were defaults until Caleb approved them with Amendment 1 on Dec 27, 2026. G3 is his call. G4 is a default, waiting on him.

- **G1: the plan is out of date against `dev` in six places,** all about which part owns which files, and "Amendment 1" says how to fix each. Caleb approved it on Dec 27, 2026, and it is folded into `docs/sprints/photos-plan.md`, committed on this branch after the boards. Parts A, B and C build from that plan. In short:
  1. The event's heading, top bar and fold are in the four `event_pages` files of `lib/features/photos/event/`, which the plan gives to B for one button. The cover on the event needs them, so they should be C's.
  2. A free group's cover goes through the store and the upload queue in `lib/features/photos/data/`, which no `photos-2` part owns. They should be C's.
  3. An event chat's 30 days belong with every other group limit, in `lib/core/config/group_limits.dart` and the server's `group_limits` (`limits-1` G). That file should be A's.
  4. No part owned copying the boards into `design/`. Done here, on Caleb's yes (G3).
  5. Six boards draw menus as stacked boxes; they are built with the one bordered list (Caleb, Dec 27).
  6. One-off covers (Decided 11) have no boards and no files, and the plan has no "Tour:" line.
- **G2: amounts go in a new file per part,** in `lib/core/theme/`: `photo_ask_amounts.dart` (A), `collage_amounts.dart` (B), `event_cover_amounts.dart` (C). Nothing is added to `photo_amounts.dart`, so the three parts don't meet there. Such a file is imported where it is used, as `event_pages_amounts.dart` is.
- **G3: the boards are in `design/` now, not left to the Join.** Caleb chose "Copy them now" on a card on Dec 27, so each part builds from the repo. Not a default: his call. Three things about the copy are defaults:
  - Each board's row in `design/INDEX.md` names the part that builds it as amendment 1 cuts them (A the ask, the count, "clears soon" and the push; B the collage; C every cover).
  - The six boards that draw a menu as stacked boxes are copied as drawn, with a note on each row that the menu is built in the bordered list.
  - The four free-group boards are copied too. Nothing on them mentions Rounds+.
- **G4: the stand-ins take the event's id and nothing else.** Part C decides what they read. `pickEventCover` is one call for an event with a cover and one without, so the four places that set a cover don't each decide which sheet to open.

## Names added or changed

None in `docs/names.json`: no table and no server function.

## For the other parts

Start from this branch's head. Your files are the ones your row lists in `docs/sprints/photos-plan.md`, with amendment 1.

- **Strings:** add yours in one block straight under your own first word, and leave the other two alone: `photosAsk…` (A), `collage…` (B), `eventCover…` (C). A push's words also need a `push…` key, which `scripts/export_push_words.py` copies to `send-push`. Don't commit `lib/l10n/generated/` changes you can avoid: the Join makes it again.
- **Opening the collage (B fills, C calls):** `context.push(AppRoutes.collage(eventId))`, which opens `CollageScreen(eventId)`. C's past event menu calls it for "Make a collage".
- **Adding photos from the ask (A calls):** `addEventPhotos` in `lib/features/photos/event/add_event_photos.dart` is the sheet the Photos page's Add opens. "See all" is `AppRoutes.eventPhotosOn(tabRoot, eventId)`.
- **The ask's row of four photos (A):** `PhotoGrid` and `EventPhotoTile` from `lib/features/photos/shared/`, with `PhotoAmounts.chatCardColumns`.
- **Setting a cover from a new photo (C):** `docs/sprints/photos-1-part-a.md`, "For the other parts": add it, wait for its key on `landed`, then call `set_event_cover`. The app has no call for `set_event_cover` yet.
- **Boards:** in `design/`, listed in `design/INDEX.md` under "Photos piece 2 · More from the photos" with your part's letter on each row. Read them there, not on the canvas.
- **Icons already there:** `photo`, `camera`, `collage`, `star`, `trash`, `flag`, `share`, `retry`, `more`, `money`, `lock`. The boards need no other.
- **Menus and sheets:** `AppMenuList` and `AppMenuRow`, whatever the board draws (Caleb, Dec 27).
- **Never tell a free group about Rounds+** (Caleb, Dec 27): no lock, no label, no hint on anything this piece adds.
- **Other work on the same files:** `lib/features/event_form/where_sheet.dart` is `places-1` B's. `lib/features/events/events_screen.dart` has one line changed on `search-1/screen`. Pull request 188 changes `supabase/functions/send-push/words.ts` and `push_words.json`. Pull requests 187 and 188 both add to the end of `lib/l10n/app_en.arb`: whoever merges `dev` after them keeps both, `dev`'s first.
- **The tour:** Home holds three stops' anchors (`home_screen.dart`, `home_rsvp_card.dart`). Part C keeps each round the control it is round today.

## Known bugs and rough edges

- The two stand-ins have no caller yet, so `/prune` would list them until Part C is merged.

## Done-when checks

None of the piece's lines is this part's: it builds no screen.

## Phone steps

None.

## Checks

Run on this branch, Dec 27, 2026, with Flutter 3.50.4:

- `python3 scripts/check_all.py`: clean (names, references, 2,391 Dart files, release guards, push words, 276 built boards, nine tour stops).
- `flutter analyze`: no issues.
- `flutter test` on `test/core/widgets/app_icon_test.dart`, `test/features/tour/tour_seams_test.dart`, `test/l10n` and `test/docs`: 37 passed. The first proves the star has its file and takes a color.
- After the boards were copied: `python3 scripts/check_all.py` clean again, and `flutter test` on `test/theme` and `test/docs`: 114 passed. Five copies spot-checked against the canvas by hash.
- No golden changes: nothing draws anything new.
- The database tests weren't run: no migration. The full suites run on GitHub with the Join's pull request, since a branch with no pull request gets no CI.
