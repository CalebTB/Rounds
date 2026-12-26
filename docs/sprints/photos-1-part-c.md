# Photos piece 1 · Part C · One photo open

Built Dec 25, 2026 on `photos-1/viewer`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-1`, Part C. Cut from `photos-1/server` at `51e3390`, which is pull request 167 and **was not merged into `dev` when this was built**. On Dec 26 the branch took `photos-1/server` at `d03d8bf` (the base the join works from, with `dev` merged in), which adds the `gal` package after Caleb's yes (Dec 25, 7:59 PM Central), and Save became real. No pull request of its own: the join merges Parts B to E.

The close folds this note into `docs/sprints/photos-1.md`.

## What was built

Builds 4, the open photo's side of Builds 8 and 9, and Motions 53 and 55. Boards: the "Rounds · Photos" canvas.

- **One photo open** (V2PhotoOpen, V2PhotoWide), in `lib/features/photos/viewer/`: the whole photo in the room between the bars, Close, "1 of 24" and the three dots over it, who added it and when under it, then Save and Share. Dark in both modes, its sheets and toasts too (`keep_dark.dart`).
- **Swipe** to the next photo and back, `space-4` apart as they slide (`photo_pager.dart`).
- **Zoom** (V2PhotoZoom): pinch up to 4 times, double tap to 2.2 times where it was tapped and back. Zoomed, a drag moves the photo. One tap hides and shows the controls (`photo_zoom_page.dart`).
- **Motion 53**: the photo grows out of its tile and the controls fade in after. Pulled down it follows the finger and gets smaller while the screen under shows through; let go far enough, or flicked, it carries on into its tile on one curve at the finger's speed, with no stop and no step back to full size (Caleb's rule, Dec 25). A short, slow pull settles back. Close and the phone's back take the same way from full size. It lands on the tile of the photo it is on. The maths is in `photo_flight.dart` and `photo_stage.dart`, the amounts in `lib/core/theme/photo_open_amounts.dart`.
- **Save** (V2PhotoSaved, V2PhotoSaveOff, Motion 55): fetches the photo's own file and hands it to `PhotoSaver` (`lib/core/photo_save/`). Saved, the button's icon pops to a check, it reads "Saved", the phone taps lightly and "Saved to your phone" rises over who added it. When the phone doesn't allow it, a sheet says how to turn it on, with Open Settings. The saver is `GalPhotoSaver`, on the `gal` package: the phone asks with its own prompt the first time (V2PhotoSaveAsk), only to add, and the picture goes into the library itself, in no album.
- **Share** (V2PhotoShare): the photo's file to the phone's own share sheet, named "Photo from Bonfire night.jpg" (`ShareSheet.sharePhoto` in `lib/core/share/`).
- **The menu** (V2PhotoMenuOwn, V2PhotoMenu, V2PhotoMenuOther): "Your photo" or "Sam's photo" over the time; Report photo on a friend's; Remove photo for whoever added it, the event's host and the group's owner.
- **Remove and Report** (V2PhotoRemove, V2PhotoRemoved, V2PhotoReport, V2PhotoReported): the menu becomes the question in the same sheet. Confirmed, the photo shrinks to 0.6 and fades, the screen closes, and the screen under says "Photo removed" or "Thanks. It's hidden for you while we look."
- **Gone** (V2PhotoGone): when someone else removes the photo while it is open, it closes and the screen under says "That photo was just removed".
- **Reduce Motion**: the photo crossfades in place in 200 ms, in and out. A pull down closes it without the photo following. The check fades in.
- **iPhone's wording** for adding to Photos, `NSPhotoLibraryAddUsageDescription` in `ios/Runner/Info.plist`, as V2PhotoSaveAsk draws it.

## What was left out, and why

- **Saving into an album named for the app or the event.** No board draws one, and an album needs reading the library on iPhone and more on Android 10. A photo goes into the library itself.
- **A photo saved on a real phone.** The package's phone side can't run in a test: the tests play the phone's answers. Phone step 9 is the proof.
- **Goldens and board shots.** `test/goldens/`, `test/board_shots/` and `docs/built-boards.json` are the join's.
- **The grid closing the gap** after a photo is removed (Motion 55's last line): the grids are Part B's and D's. This part reads the event's photos and the album again, so they have the change.
- **"Make it the event cover"** in the menu: `photos-2` Part C.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb, unless a line says otherwise.

- C1. A photo the event no longer has closes as gone, also when that is found just as it opens (a tile that was a moment out of date).
- C2. Anything the phone says other than yes or no (no room, a picture it can't read, no answer at all) is the one message, "Couldn't save the photo. Try again." A no, at the prompt or as it adds, is the Settings sheet.
- C3. "Saved" lasts while the photo screen is open, per photo, and the button does nothing more: a second tap doesn't save a second copy.
- C4. Save, Share, Remove and Report show no working state: no board draws one. A second press while one runs does nothing.
- C5. Remove and Report run once the sheet has closed. If one doesn't go through, the photo stays and a toast says so with Retry, which doesn't ask twice.
- C6. The menu's title changes at once as its body fades to the question; the sheet's header is a shared component with no fade of its own.
- C7. The menu offers Remove to whoever added the photo, the event's host and the group's owner (the plan, Builds 4). Until the event and group have been read it offers it only on your own. The server decides either way.
- C8. Someone who has left the group reads "Someone", and their photo "Someone's photo". No board draws it.
- C9. One tap waits out the double tap (about a third of a second) before it hides the controls, since a double tap zooms.
- C10. A pinch goes to 4 times. No board draws it.
- C11. A short pull settles back on `easeSettle` in `durationBase`. The pull's reach (420 on the 844 board) scales with the screen's height.
- C12. With no tile to go to (scrolled away, or opened with no tile), the photo fades in and out where it is, also after a pull.
- C13. While a photo is open its tile is covered with a tile's own empty `fill`, drawn by this screen under its dark ground, so the photo is in one place only. The tile itself isn't told to hide: it is Part A's.
- C14. A removed or reported photo shrinks and fades as the screen closes, in `durationBase`. Gone by someone else's hand, it only fades.
- C15. The toasts the screen under shows are confirm toasts (a check). V2PhotoGone draws a photo icon, which the toast component doesn't have.
- C16. "Saved to your phone" comes in on Settle, as Motion 55 draws it, in the room between the bars.
- C17. Opened by its path alone, with no tile, the screen shows the loader, or "Couldn't load this photo" with Try again. No board draws it. Nothing opens it that way today.
- C18. When a free group's pass has lapsed nothing changes here: the photo opens, saves and shares as long as the server lets it be read (Builds 8).
- C19. iPhone has the add-only wording, `NSPhotoLibraryAddUsageDescription`. The library wording that was already there for the group's picture is untouched.
- C20. Android's manifest gets `WRITE_EXTERNAL_STORAGE` up to version 29, as the package's own steps give it. Only Android 9 and earlier ask the person; Android 10 and later need nothing and never ask. `requestLegacyExternalStorage` is left out: it is only for albums.
- C21. The phone is asked before the picture is handed over, so a no adds nothing. The name goes without its `.jpg`: the package reads the kind of picture from the picture.

## Names added or changed

No table or server function. New in the code: `PhotoSaver`, `GalPhotoSaver`, `PhotoSaveOutcome`, `PhotoSaveFailure`, `photoSaverProvider`; `ShareSheet.sharePhoto`; `PhotoOpening` and `PhotoLeft` (what a tile hands the screen, and what it closes with).

## For the other parts

- **`openPhoto(tile, photo)` is unchanged**, so B, D and E call it as agreed. It now also shows the after-close toast in the tile's nearest `ToastHost`: a screen inside the tabs has the shell's.
- **A `PhotoPlacesScope` round the tiles** is what makes the photo fly from and to its tile. Without one it fades.
- **After Remove or Report** this part invalidates `eventPhotosProvider(eventId)` and, when the event has a group, `photoAlbumProvider(groupId)`.
- **Files touched outside this part's own:**

| File | Why |
| --- | --- |
| `lib/core/theme/photo_open_amounts.dart` (new) | The amounts Motions 53 and 55 draw that no token names. The Dart check allows a written value only under `lib/core/theme/`. It is imported by its own path; `theme.dart` isn't changed |
| `lib/l10n/app_en.arb`, `lib/l10n/generated/` | The `photoOpen` block, 36 strings, directly under `photoOpenSave`. The generated files are committed so the branch builds; the join makes them again |
| `test/support/fake_share_sheet.dart` | `sharePhoto`, so every test's share sheet still implements `ShareSheet` |
| `test/features/photos/shared/photo_tiles_test.dart` | One test, "a tile opens its photo": its event now has the photo it opens, since one the event doesn't have closes as gone (C1). What it checks is the same |

- **`gal` is in and used** (`lib/core/photo_save/gal_photo_saver.dart`). `android/app/src/main/AndroidManifest.xml` has one new permission line, for Android 10 and earlier (C20): the store listing's and privacy notes' owners should know the app now adds to the phone's photos and never reads them.
- **For the join's board shots:** this part builds V2PhotoOpen, V2PhotoWide, V2PhotoZoom, V2PhotoSaved, V2PhotoSaveOff, V2PhotoMenuOwn, V2PhotoMenu, V2PhotoMenuOther, V2PhotoRemove, V2PhotoRemoved, V2PhotoReport, V2PhotoReported and V2PhotoGone, each with its dark twin, which looks the same. V2PhotoSaveAsk and V2PhotoShare are the phone's own sheets. `test/features/photos/viewer/photo_viewer_kit.dart` opens the screen on fakes.
- **Tour:** no stop's control is in this part.
- **`photos-2` Part C** adds its menu line in `photo_menu_sheet.dart`.

## Known bugs and rough edges

- Saving twice in two visits adds the photo twice: the app doesn't remember what it saved once the photo screen closes (C3).
- The flying photo and the cover over its tile are square. A tile with `radius-xs` corners shows a hair of `fill` at each corner while the photo is pulled, and the photo's corners round only when it lands. `PhotoPlaces` could carry each tile's radius; it is Part A's.
- On the smallest phone at the largest text, "Save" and "Share" are each shrunk to fit their half, by different amounts.
- If removing says the photo isn't yours to remove, the toast is the plain "Couldn't remove the photo", with a Retry that can't help.
- While Remove or Report waits on the server nothing shows (C4). On a slow connection that is a second or two.
- The tests' photos are one pixel, so no test sees a real picture: how the photo itself looks as it flies is a phone step.
- No `/design-check` or reviewer pass was run: this thread works without subagents unless asked. The states were drawn to pictures and compared with the boards by eye.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 5. Removing a photo removes its files | Passed for this part's half | The screen calls `remove`; the files are Part A's (`event_photos_test.sql`, `clear-photos`) |
| 6. Screens match their boards, light and dark, and the motions play, with Reduce Motion crossfades | Passed in tests; the look on a phone not run | `photo_flight_test.dart`, `photo_viewer_test.dart`, `photo_viewer_actions_test.dart`. Goldens are the join's |
| Builds 4: full screen, pinch, swipe, who and when, save, share, remove | Passed in tests, with the phone's side of Save played; a real save and pinch are phone steps | The same tests |
| Builds 8: a lapsed group's photos can be seen and saved | Not run | Nothing here asks about the pass (C18); a phone step |
| Builds 9: report a photo | Passed | `photo_viewer_actions_test.dart`, "Report" |

Lines 1 to 4, 7 and 8 are other parts'.

## Phone steps

Two phones in a Rounds+ group, as Sam (owner), Jordan (host of the event) and Taylor (member). An event with a dozen photos from at least two people.

1. As Taylor, open the event's Photos and tap a photo in the middle of the grid. See it grow out of its tile, then the bar and the buttons fade in. Its tile is empty underneath.
2. Swipe left and right. See the next photo slide in with a gap, and "2 of 12" and the name change.
3. Pinch in and out. Double tap, drag the zoomed photo around, double tap again. Tap once: the controls go; again: they come back.
4. Pull the photo down slowly a little and let go: it settles back. Pull it down far and let go while still moving sideways: it carries on in one move, bending into its tile, with no pause and no jump back to full size. Flick it down quickly from a short way: the same.
5. Swipe to another photo, tap Close: it lands on that photo's tile. Scroll the grid first so the tile is off screen and try again: it fades.
6. On Android, the back gesture closes it the same way.
7. Turn on Reduce Motion (iPhone: Settings, Accessibility, Motion). Open and close: a quick fade, nothing flies. Pull down: it closes without following.
8. Tap Share: the phone's sheet shows the photo named "Photo from …". Send it to yourself and open it: the full photo.
9. Tap Save. Allow the prompt, see the check, "Saved" and "Saved to your phone", and the photo in the phone's Photos. Then turn the permission off in Settings and tap Save on another photo: the sheet "Rounds can't save photos", and Open Settings opens Rounds' page.
10. As Taylor on Sam's photo, the three dots: "Sam's photo", Report photo only. On Taylor's own: "Your photo", Remove photo only. As Jordan and as Sam on someone else's: both.
11. As Taylor, Remove on your own photo, Cancel: nothing changes. Remove again and confirm: it shrinks away, the grid says "Photo removed", and the other phone loses it within a few seconds.
12. As Taylor, report Sam's photo: "Thanks. It's hidden for you while we look." It is gone for Taylor and still there for Jordan.
13. Open the same photo on both phones and remove it on one: the other closes and says "That photo was just removed".
14. In light mode the open photo, its menu and its toasts are still dark, and the status bar's clock is light over it.
15. At the largest text size on a small phone, the bar, the name, Save and Share all fit.

## Checks

Run on Dec 25 and 26, 2026, in a cloud thread on Linux with Flutter stable 3.50.4. The first four rows were run again on Dec 26 after `gal` came in.

| Check | Result |
| --- | --- |
| `python3 scripts/check_all.py` | Clean: names, references, Dart (2268 files), release guards, push words, board shots (220), tour (9 stops) |
| `flutter analyze` | No issues found |
| `flutter test test/features/photos test/core/share test/core/photo_save` | 135 tests, all passed, on the files as committed |
| `flutter test` (everything) | 7,427 passed, none failed, 25 skipped (none of them this part's), on the branch with `gal` and `photos-1/server` at `d03d8bf` in |
| Database tests | Not run: this part changes no migration and no server function |
| Board shots and goldens | Not made: the Join owns them |
| Real phones | Not run: the phone steps above are for Caleb |

No reviewer or design check subagent was run. The states were drawn to scratch pictures and compared with the boards by eye.
