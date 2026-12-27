# Photos piece 1 · Part D · The group album

Built Dec 25, 2026 on `photos-1/album`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-1`, Part D. Cut from `photos-1/server` at `51e3390`, which is pull request 167 and **not yet merged into `dev`**. No pull request of its own: the Join merges Parts B to E on `photos-1/photos`.

Boards: the approved canvas "Rounds · Photos", V2Album, V2AlbumYear, V2AlbumEmpty, V2AlbumLoading, V2AlbumLapsed, V2AlbumCrew, V2AlbumManage and DarkV2Album, with Motion 56 "Through the album".

The close folds this note into `docs/sprints/photos-1.md`.

## What was built

Builds 6: the group album, its jump by year, its card on Crew and its row in Group settings. Everything is in `lib/features/photos/album/`.

- **The album** (`photo_album_screen.dart`): "Album" over the group's name and what the album holds, then every event that has photos, newest first, each under its year. An event shows its name, its day and count, and its newest photos. It reads Part A's `photoAlbumProvider`, so it shows only events the person can open, and it is heard live while it shows. A pull down reads it again.
- **An event in it** (`album_event_section.dart`): one row of three photos, or two rows for an event with 30 photos or more. When the event has more photos than tiles, the last tile is dimmed under "+9". The name and that tile open the event on its Photos page; any other photo opens full screen (Part C's viewer, through `openPhoto`).
- **The jump by year** (`album_body.dart`, `album_year_chips.dart`, `album_year_glide.dart`): a pill per year under the title. Tap one and it fills, and the list glides to that year (Motion 56: Fade/fast, Glide/base). The fill follows the list too: scroll into 2026 by hand and 2026 fills. A long jump moves the list to within a screen first, so only the last screen glides. With Reduce Motion the list jumps with the fast crossfade. A finger on the list takes it over from a glide.
- **Its states:** the skeleton on the first load (`album_skeleton.dart`, V2AlbumLoading), the empty state with "Pick a past event" (`album_empty.dart`, V2AlbumEmpty), an error state with Try again, and Part E's lapsed line under the title once Rounds+ has ended (`album_title.dart`, V2AlbumLapsed).
- **The card on Crew** (`album_crew_card.dart`, V2AlbumCrew), under the crew chat's card: "Album", "85 photos · newest from Snow cabin" and four photos in a row. It unfolds once the album has a photo. One line added to `lib/features/crew/crew_list.dart`.
- **The row in Group settings** (`album_manage_row.dart`, V2AlbumManage): "Album" over "85 photos from 4 events", directly above Mute this group, for the owner and for a member. One line each in `manage_owner_body.dart` and `manage_member_body.dart`.
- **Ways in and out** (`album_route.dart`): the album is pushed over the page it was opened from, and its back button names that page, "Crew" or "Group settings".
- **Words:** 15 strings under `photosAlbum…` in `lib/l10n/app_en.arb`, after Part A's `photosAlbumTitle`.
- **Tests:** 67 in `test/features/photos/album/` (the sums, each state, the jump, the ways in, and every screen on the smallest and the largest phone at 1, 2 and 3.1 times the text size).

## What was left out, and why

- **Goldens and board shots.** `test/goldens/`, `test/board_shots/` and `docs/built-boards.json` are the Join's. See "For the Join".
- **A photo fading in over its plain tile** (Motion 56's last note, 200 ms). The tile is Part A's `lib/features/photos/shared/photo_tile.dart`, which every photo screen draws with, and it shows a photo the moment it loads. It is not Part D's file.
- **The lapsed line's words and look.** Part E's. Part D only places `PhotosLapsedLine` under the title.
- **The event's Photos page and its back button reading "Album".** Part B's screen.

## Schema changes

None. The album reads Part A's `photo_album`.

## Decided

Defaults picked while building. None is confirmed by Caleb; each is one place to change.

1. **A second row of photos from 30.** The board gives New Year's Eve (31 photos) two rows and Bonfire night (24) one, with no rule drawn. `albumSecondRowFrom` in `album_tiles.dart`.
2. **"+N" counts the photos not shown as tiles,** sits on the last tile, and that tile opens the event's Photos page.
3. **Year pills only when the album spans two years or more.** The first year's pill goes back to the very top. The last year fills when the list reaches its end, since a short last year can't reach the top.
4. **An event with no day yet** (its poll is still open) is filed under the year of its newest photo, and its line is the count alone.
5. **The Crew card shows only once the album has a photo,** and also for someone alone in their group. Its four photos are the newest of each event in turn, so more than one night shows. "newest from" names the album's first event. The whole card is one button.
6. **The Group settings row shows for a group whose Rounds+ is on or has ended,** and reads "No photos yet" while the album is empty. A group that never had Rounds+ gets no row and no card, as the canvas decided ("no album").
7. **Back names where you came from:** "Crew" from the card, "Group settings" from the row. Opened by a link, it names its tab.
8. **An event opens over the album,** so back returns to the album. In the Money tab, which has no event pages, it opens in the Events tab instead.
9. **"Pick a past event" opens Events on Past.** It is left out once Rounds+ has ended (nothing can be added) and when the album isn't the selected group's.
10. **The error state's words** ("Couldn’t load the album"): no board draws one.
11. **At the largest text on a small phone the title scrolls away with the list** and only the pills stay, once the title and pills would take more than half the screen. The boards pin both; pinned, they would leave no room for photos there.
12. **An event's name stops at two lines** with "…". Long words shrink to fit rather than break.
13. **A pull down reads the album and the Rounds+ state again.**

## Names added or changed

None in `docs/names.json`. No table, server function or route was added.

## For the Join

- **Keep the `photosAlbum…` block** in `lib/l10n/app_en.arb` and make `lib/l10n/generated/` again. This branch carries its own generated copy so its tests run.
- **Look changes: 14 shipped goldens change,** because Group settings gains the Album row whenever the group has Rounds+, which the test world's groups do: MvpManage, MvpManageLeave, MvpManageMember, MvpManagePhoto, MvpManageTransfer, V2ManageMute and V2NudgeDown, each light and dark. They show "Album · No photos yet" above Mute this group. Either make them again and list them under "Look changes", or give those shots a group that never had Rounds+ (`FakeEventPhotos(passes: …)`) to keep them as they are. This branch leaves them failing: the goldens are the Join's.
- **New board shots:** V2Album, V2AlbumYear, V2AlbumEmpty, V2AlbumLoading, V2AlbumLapsed (needs Part E's line), V2AlbumCrew, V2AlbumManage and their dark boards. `test/features/photos/album/album_test_kit.dart` has `boardAlbum`, the album the boards draw.
- **`manage_owner_test.dart`** now expects the Album row in the owner's and the member's lists.
- **The Money tab** has the album's route and no route for an event's Photos page (`app_tabs.dart`, the groundwork). Part D sends that tap to the Events tab (Decided 8). If the Join adds the route to Money, remove `_eventTabs` from `album_route.dart`.

## Known bugs and rough edges

- **Photos don't fade in** (see "What was left out").
- **A pull down on Crew or on Group settings doesn't read the album again.** `crew_screen.dart` and `manage_screen.dart` aren't Part D's. The Crew card is heard live, so a new photo still lands; the Group settings row reads once when the screen opens.
- **Once Rounds+ has ended, a `space-3` gap sits under the title** where Part E's line will be, until Part E fills it.
- **The year under a jump is an estimate until the list has laid out the events between.** The glide reads the heading's place again every frame, so it lands on the heading; on a very long album the first frames of a jump can move faster than the last.

## Done-when checks

- **4. The album lists every event with photos, newest first, and the year jump works.** Tests: `photo_album_screen_test.dart` (the list, its order, its counts, live changes) and `album_year_jump_test.dart` (the pill fills and the list lands on the year's heading, by glide and with Reduce Motion; the fill follows a scroll by hand). That it shows only events the person can open is Part A's `photo_album_test.sql`.
- **6. Screens match their boards, light and dark, and the motions play.** Compared side by side with the boards at 390 by 844: the album, the album at 2026, empty, loading, the Crew card and the Group settings row. Goldens come with the Join. Motion 56 is tested for its end states; how it feels is a phone step.

## Phone steps

In a group with Rounds+ and photos on events in two different years:

1. Crew: the Album card sits under Crew chat with four photos. Tap it. Back reads "Crew".
2. Tap the older year's pill: it fills and the list glides there. Scroll back up by hand: the newer year fills again.
3. Tap an event's name: its Photos page opens, and back returns to the album at the same place. Tap a photo: it opens full screen.
4. Group settings: the Album row sits above Mute this group. Tap it. Back reads "Group settings".
5. Turn on Reduce Motion and tap a year: the list fades to that year with no slide.
6. Set the text size to the largest: the title scrolls away, the pills stay, nothing is cut.
7. In a free group: no card on Crew and no row in Group settings.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`, the whole repo: no issues.
- `flutter test`, the whole suite: 7,371 passed, 25 skipped, 15 failed. Fourteen are the Group settings goldens under "For the Join". The fifteenth was this part's own Reduce Motion touch test, caught while its fix was being checked against the old code; it and all 119 tests under `test/features/photos/` pass on the head.
- Design check (the `reviewer`, against the boards' own CSS): spacing, styles, radii, order and motion tokens match. One must-fix, fixed with a test: a finger on the list in the dip of a Reduce Motion jump left the list faded. Also fixed: the event heading takes taps from `tap-min` of room, and the order test walks every event.
- No database tests: no migration.
- No CI: it runs on pull requests, and this branch has none until the Join.
