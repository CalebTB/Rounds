# Photos piece 2 · Part B · The collage

Built Dec 27, 2026 on `photos-2/collage`, from the approved `docs/sprints/photos-plan.md` with Amendment 1 (approved by Caleb on Dec 27, 2026), piece `photos-2`, Part B. Cut from the groundwork `photos-2/more` at `ccbf898`, with `dev` at `118b2dc` merged in. No pull request: the Join's, "Photos 2 · More from the photos", carries it into `dev`.

The close folds this note into the piece's own note.

## What was built

Builds 3, "Share a collage": pick up to six photos from one event and get one picture with the event's name, date and a small Rounds mark, sent through the phone's share sheet.

- **Collage, beside Add,** on a past event's Photos page (V2CollageStart), in `event_photos_page.dart`. At large text the two buttons go under the count.
- **Picking** (V2CollagePick, V2CollagePickFull): each tap numbers a photo, another takes it out and the numbers close up. With six picked the rest fade back until one is taken out.
- **The collage and its three layouts** (V2CollageGrid, V2CollageBig, V2CollagePrints, V2CollageSix, V2CollageSizes), for one to six photos each. The three layout marks are drawn from the same cells as the collage.
- **Sharing** (V2CollageShare): the picture is drawn again at 1,440 by 1,800 and written as a JPEG away from the screen's thread, then handed to the phone's share sheet as "Bonfire night collage.jpg".
- **Motion 58:** the numbers pop on, Next sends the picked photos gliding from the grid into the collage, and a new layout moves each to its new place. Reduce Motion gets the fast crossfade.
- Loading, failing and no photos, with the Photos page's own states.

The files are `lib/features/photos/collage/`, `lib/core/theme/collage_amounts.dart` and the `collage…` words in `app_en.arb`.

## What was left out, and why

- **The goldens and `docs/built-boards.json`.** The Join owns both. What it needs is under "For the other parts".
- **The Cover button** that two boards draw beside Add. It is Part C's.

## Schema changes

None.

## Decisions made along the way

Each is a default, waiting on Caleb.

- **B1: Collage shows only once the event is over,** as its board does, and not after Rounds+ has ended or on a cancelled event. It stays while photos upload and when the event is full.
- **B2: Next waits for the first photo.** One is enough for a collage, since the plan says one to six.
- **B3: photos are placed in the order they were picked.** The first is the big one. The collage opens on Grid, and going back to pick keeps the layout.
- **B4: the collage is always in the light colors,** as its dark boards draw it, and its words don't follow the phone's text size: everyone it is sent to sees the same picture.
- **B5: a long event name ends in "…"** before the mark. An event with no day shows only its name.
- **B6: the shared picture has square corners,** so no app shows a colored edge round them. On screen they are round, as on the board.
- **B7: the collage takes at most 60% of the screen under the top bar,** so the layouts and Share show with it on a small phone. No board draws one.
- **B8: Back plays the motion the other way.** The board only draws it forward. A picked photo scrolled out of sight fades in where it belongs.
- **B9: closing the collage drops the picks.** A photo removed from the event while the collage is open leaves it, and if none are left the page goes back to picking.
- **B10: when it can't be made,** a toast says so with Try again. No board draws it. Back works while it is being made and gives up on it.

## Names added or changed

None in `docs/names.json`: no table and no server function.

## For the other parts

- **Part C:** V2EventCoverUpcomingPhotos and V2EventCoverTodayPhotos draw a Cover button beside Add, in `event_photos_page.dart`, which is this part's file. The buttons are in a `Wrap` there, so Cover is one more child. Say so to the Join. The past event menu opens the collage with `context.push(AppRoutes.collage(eventId))`.
- **The Join:**
  - **Look changes:** nine shipped boards gain the Collage button, light and dark, so 18 goldens need making again: V2PhotosAll, V2PhotosFew, V2PhotosFull, V2PhotosFailed, V2PhotosOffline, V2PhotosUploading, V2PhotoGone, V2PhotoRemoved, V2PhotoReported. In V2PhotosFull and V2PhotosUploading the page also starts a few points lower, since the line now has a button in it. In V2PhotosFew the count takes two lines.
  - **New shots:** V2CollageStart, V2CollagePick, V2CollagePickFull, V2CollageGrid, V2CollageBig, V2CollagePrints and V2CollageSix, light and dark. `BonfireShot` with 24 photos opens them all. The collage's pictures are decoded for real, so after Next give them a moment in `tester.runAsync`. V2CollageShare is the phone's own sheet, and V2CollageSizes is a sheet of layouts, not a screen.
- **`hidden-1`:** the locked branch at the top of `build()` in `event_photos_page.dart` is as it was.

## Known bugs and rough edges

- If a photo's file is gone from the server while the event still lists it, the collage can't be made, and the toast says to check the connection. Taking that photo out fixes it.
- Making the picture reads all six photos at full size at once, about 75 MB while the collage is open. Fine on paper, not yet seen on an old phone.

## Done-when checks

- **"A collage of one to six photos looks right in each layout": passed in tests.** `collage_writer_test.dart` makes the real file for all 18 and checks its size and that each photo is where the layout puts it. `collage_layout_test.dart` checks the numbers against V2CollageGrid. Each screen was drawn and compared with its board by eye, light and dark. Not yet seen on a phone.

## Phone steps

1. Sign in as someone in a group with Rounds+, open an event that is over with at least seven photos, and tap Photos. Collage is beside Add.
2. Tap Collage, then six photos. Each gets its number, and the rest fade back. Tap one of the six: the numbers after it close up.
3. Tap Next. The photos glide into the collage, with the event's name, its date and the Rounds mark under them.
4. Tap Big one, then Prints. The photos move to their new places, and the first one you picked is the big one.
5. Tap Share. The phone's share sheet opens with the picture. Send it to yourself: it is sharp, and the same as on the screen.
6. Go back to Photos and make one with a single photo, and one with three.
7. Turn on Reduce Motion and do steps 2 to 4 again. Things fade and nothing moves.
8. Open an event still to come. There is no Collage button.

## Checks

- `python3 scripts/check_all.py`: clean. `flutter analyze`: no issues.
- The whole `flutter test`: 8,214 passed, 25 skipped, 20 failed. 18 are the goldens listed above, which the Join makes again. The other 2 were new collage tests, written while the suite was running against the code from before the review's fixes.
- `test/features/photos/collage/` and `event_photos_page_test.dart`, run again on the final code: all 86 passed, those 2 with them.
- A fresh-eyes review against the boards, the plan and the rules: one must-fix (Back was refused while a share waited for a signal), fixed and tested.
- No migration, so no database tests.
