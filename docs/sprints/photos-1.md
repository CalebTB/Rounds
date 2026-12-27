# Photos piece 1 · Event photos and the group album

Dates: Dec 25 to 27, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag. It is part of Rounds+ and ships with 2.0.

Plan: `docs/sprints/photos-plan.md`, piece `photos-1`, approved by Caleb on Dec 25, 2026 (2:48 PM Central), part of `docs/sprints/2.0-plan.md`. He changed it the same afternoon: the event is two pages, Details and Photos, and photos can be added before and during an event (3:20 and 3:22 PM). The boards on the Rounds · Photos canvas were approved on Dec 25 (4:30 PM). Five parts and a Join:

- Part A · Storage and rules: [`photos-1-part-a.md`](photos-1-part-a.md) (`photos-1/server`, [PR 167](https://github.com/CalebTB/Rounds/pull/167), merged Dec 25)
- Part B · The event's two pages and its Photos page: [`photos-1-part-b.md`](photos-1-part-b.md) (`photos-1/event-photos`)
- Part C · One photo open: [`photos-1-part-c.md`](photos-1-part-c.md) (`photos-1/viewer`)
- Part D · The group album: [`photos-1-part-d.md`](photos-1-part-d.md) (`photos-1/album`)
- Part E · Locked and lapsed states: [`photos-1-part-e.md`](photos-1-part-e.md) (`photos-1/locked`)
- The Join, which merged B to E and made the board shots: [`photos-1-join.md`](photos-1-join.md) (`photos-1/photos`, [PR 171](https://github.com/CalebTB/Rounds/pull/171), merged Dec 27, 1:19 PM Central)

The close is on `photos-1/close`; phone steps in [`photos-1-phone-steps.md`](photos-1-phone-steps.md). Nothing has been run on a phone or against the real Storage.

## What was built

Boards: the Rounds · Photos canvas, copied into `design/` by the Join (this piece's 43 boards with their dark twins, and Motions 53, 54, 55, 56 and 60). 38 are built screens with goldens, light and dark, listed in `docs/built-boards.json` under `photos-1`. The other five are the phone's own screens (`V2PhotosPicker`, `V2PhotosCamera`, `V2PhotosCameraUse`, `V2PhotoSaveAsk`, `V2PhotoShare`).

**On the server** (Part A, Builds 1 and the rules behind 3 to 9):

- A photo is one row in `event_photos` and two JPEGs in the private bucket `event-photos`: the photo (2048 pixels on its long side) and a small copy for grids (480). Nothing about it touches a chat. Only the picture leaves the phone: where and when it was taken aren't in the file.
- Who sees it, row and files alike: active members of the event's group who can open the event, less the people they blocked. A one-off event has no group, so no photos.
- Adding is three steps, each safe to send again (`start_event_photo`, the two uploads, `finish_event_photo`). Rounds+ and the ceiling of 300 an event are checked in the first step, and Storage's own rule asks again before it takes a file.
- Removing (`remove_event_photo`) is for whoever added it, the event's host and the group's owner. The `clear-photos` Edge Function deletes the files within seconds. Reporting (`report_event_photo`) goes into the reports the app already has. The cover (`set_event_cover`) is there for `photos-2`.
- The album's read, `photo_album`, runs as the caller, so the photos' own rules decide what it lists.

**The event as two pages** (Part B; `V2EventDetails`, `V2EventDetailsUpcoming`, `V2PhotosScrolled`; Motion 60), in `lib/features/photos/event/` and `lib/features/event/event_screen.dart`: Details and Photos side by side under one heading and one switch. A swipe or a tap on the switch turns the page, and a swipe from the left edge still goes back. As a page scrolls the heading folds away, the switch stays under the top bar, and the bar takes the event's name, with "+" on Photos.

**The Photos page** (Part B; `V2PhotosAll`, `V2PhotosFew`, `V2PhotosEmpty`, `V2PhotosLiveEmpty`, `V2PhotosUpcoming`, `V2PhotosLoading`, `V2PhotosError`, `V2PhotosFull`): the count line, Add, and the grid edge to edge, newest first, live.

**Adding** (Parts A and B; `V2PhotosAdd`, `V2PhotosUploading`, `V2PhotosUploadingEvent`, `V2PhotosFailed`, `V2PhotosOffline`; Motion 54): up to 20 from the phone's picker, or one from its camera. Each shows at once under a ring and pops in as it lands. The queue is app-wide (`lib/features/photos/data/photo_uploads.dart`): it makes each photo smaller, uploads two at a time, waits while offline, carries on when the person leaves the screen, and keeps a failed one with Try again.

**One photo open** (Part C; `V2PhotoOpen`, `V2PhotoWide`, `V2PhotoZoom`, `V2PhotoSaved`, `V2PhotoSaveOff`, the three menus, `V2PhotoRemove`, `V2PhotoRemoved`, `V2PhotoReport`, `V2PhotoReported`, `V2PhotoGone`; Motions 53 and 55), in `lib/features/photos/viewer/`: the photo grows out of its tile and goes back into it, pulled down in one move (Caleb's rule, Dec 25). Swipe between photos, pinch and double tap to zoom, who added it and when, Save to the phone's library (`gal`, add-only), Share to the phone's sheet, and a menu to remove or report. Dark in both modes.

**The group album** (Part D; `V2Album`, `V2AlbumYear`, `V2AlbumEmpty`, `V2AlbumLoading`, `V2AlbumCrew`, `V2AlbumManage`; Motion 56), in `lib/features/photos/album/`: every event with photos, newest first, under its year, with a jump by year. Reached from a card on Crew and a row in Group settings.

**Locked and lapsed** (Part E; `V2PhotosLocked`, `V2PhotosLapsed`, `V2AlbumLapsed`), in `lib/features/photos/locked/`: a group that never had Rounds+ gets one locked card on a past event's Photos page, with three drawn sample pictures and See Rounds+. Once Rounds+ has ended, the photos stay under a line with Renew, and Add is gone.

**From the Join:** the 76 goldens; the Past pill on the title's line (Caleb, Dec 25, 8:26 PM); Motion 56's fade on the shared tile; pull down on Crew and Group settings reads the album again.

**From the close** (its review's two must-fixes, both on `photos-1/close`):

- With Reduce Motion on, a photo whose place in the grid changes fades in there over the fast crossfade. Before, the grid jumped when a removed photo's place closed, where Motion 55 asks for a crossfade (`lib/features/photos/event/event_photos_grid.dart`, two new tests in `test/features/photos/event/event_photos_page_test.dart`).
- The amounts the event's two pages are drawn with moved from the feature's folder to `lib/core/theme/event_pages_amounts.dart`, where every other amounts file is. Only the file's place and the imports of its eight users and two tests changed.

## What was left out, and why

- **Everything in `photos-2`:** the ask in the event chat, the month for Rounds+ event chats, the collage and event covers on screens. The server's `set_event_cover` and the empty collage route are groundwork only. Free covers (Decided 10) are `photos-2` Part C's; until then a cover needs Rounds+.
- **The Buy screen.** See Rounds+ and Renew open Group settings until `plus-1` builds it (Decided 12). `openRoundsPlus` in `lib/features/photos/locked/open_rounds_plus.dart` is the one place to change.
- **Photos for one-off events, web guests and app guests outside the group** (Decided 6 and 11, A1).
- **Keeping uploads when the app is closed.** A photo still on its way then is lost from the queue and has to be picked again.
- **Real upload progress.** Supabase's client reports the step and not the bytes, so the rings fill in steps (B1).
- **An album on the phone** named for the app or the event. A saved photo goes into the library itself.
- **An event's Photos route under the Money tab** (J2). From the album opened there, an event opens in the Events tab.
- **The date poll's "Picking a day" pill** beside its title: its own small fix, on its own branch.
- **Board shots as screenshots** (`/board-shots`): once the piece ships. `shipped` and `canvas` are null for the 38.

## Schema changes

- `supabase/migrations/20261226020000_event_photos.sql`: tables `event_photos` and `event_photo_trash`; `reports` gains `photo_id` and `photo_group_id`; the bucket `event-photos` with two rules; `event_photos` joins the live publication; functions `my_photo_event_ids`, `event_photo_path`, `event_photo_id`, `event_photo_may_upload`, `start_event_photo`, `finish_event_photo`, `remove_event_photo`, `set_event_cover`, `report_event_photo`, `event_photos_follow_profile`, `event_photos_to_trash`, `kick_clear_photos`, `clear_event_photos`, `event_photo_files_due`, `event_photo_files_cleared`; `resolve_report` and `check_rate` made again; `app_config` keys `event_photos_max_count` (300), `event_photos_uploading_max_count` (20) and `rate_photos_max_count` (300 an hour). Errors RD100 `photos_need_plus`, RD101 `photos_full`, RD102 `photo_not_found`, RD103 `photo_files_missing`, RD104 `not_your_photo`.
- `supabase/migrations/20261226020100_photo_album.sql`: function `photo_album`.
- Edge Function `supabase/functions/clear-photos/`, which shares send-push's address and secret.

Both migrations reached staging with the merges. Neither is on live: that waits for the 2.0 release.

## Decisions made along the way

Every part's decisions keep their numbers in its note: A1 to A15, B1 to B21, C1 to C21, Part D's 1 to 13 (D1 to D13 below), E1 to E10 and the Join's J1 to J8. All are defaults waiting on Caleb unless the note says otherwise. The ones a person sees are gathered in `docs/handoff/open-questions.md`. The ones a later piece must build on are in `docs/handoff/decisions.md`.

Caleb's own calls while it was built, all Dec 25: the photo tables in the spec (4:29 PM), the `image` package (4:30 PM), the `gal` package for saving (7:59 PM), the Past pill on the title's line (8:26 PM), and copying the approved boards into `design/` (8:54 PM).

The close's:

- **Z1: with Reduce Motion on, a moved photo fades in at its new place.** It applies whenever a tile changes place, so also to the photos that make room when new ones arrive (Motion 54: "photos crossfade in").
- **Z2: `EventPagesAmounts` lives in `lib/core/theme/`,** imported by its own path as `photo_open_amounts.dart` is, so `theme.dart` isn't touched. It still holds `eventHolds` (300), the phone's copy of the server's ceiling; the review would rather see that in `lib/core/config/`. Left for whoever next touches it.
- **Z3: the app's full test run is GitHub's,** on `dev` with both pull requests in (Caleb's testing rule of Dec 13). The close ran the database tests, the photo, event, Crew and Group settings tests and the checks itself.
- **Z4: no size was measured off a phone.** Done when 7 stands on Part A's 0.5 MB from sample pictures. Nothing is in a real bucket yet; phone step 4.6 is where a real one gets read.

## Names added or changed

Tables `event_photos` and `event_photo_trash`, and the 16 functions under "Schema changes", all in `docs/names.json`. The Edge Function `clear-photos`. No tab or route name a person sees changed. In the code the event's headings got their own names (`EventPageHeading`, `PastEventHeading`); nothing was renamed.

## Known bugs and rough edges

From the parts, still true:

- The rings move in steps; a large photo on a slow connection sits at six tenths until it lands (B1).
- An upload is lost if the app is closed before it lands (Part A).
- Two copies of one photo picked twice are two photos. Saving the same photo on two visits adds it to the phone twice (C3).
- While Remove or Report waits on the server nothing shows, a second or two on a slow connection (C4).
- The flying photo is square; a tile's rounded corners show a hair of `fill` while it is pulled (Part C).
- At the largest text on the smallest phone the event's heading is taller than the screen, and the switch scrolls away with it (B16).
- The lapsed line is 6 points taller than its board, and both padlocks are 18 where the board draws 14 and 20 (E5, E6).
- After See Rounds+ or Renew, getting back to the event means tapping its tab (E1).
- On staging, a removed photo's files wait until the Vault secrets for pushes are set there. Nobody can open them meanwhile.

From the close's access audit (all low; nothing serious or medium):

- A link to a photo that the app has already been given works for up to 6 hours (`photoLinkLife`), so someone who leaves or is removed can still load photos they had on screen until then. The same holds for profile and group photos since Sprint 16.7.
- A reported photo is hidden from its reporter by `photo_album` and by the app's read of the event, not by the row's or the files' rule. Reading the server directly, the reporter can still fetch it.
- The owner can't remove a photo on an event made for only some of the group when the owner isn't one of them: they can't see it. The plan says the owner can remove any.
- Someone who leaves the group can no longer remove the photos they added. The photos staying is Decided 5; whether the leaver can still take theirs down isn't decided.
- A removed photo's id can't be started again on its own event, but could be on a different one. The old files stay unreadable either way, so nothing comes back; only A10's wording ("never used again") is wider than the rule.

From the close's review (should-fix, not taken):

- **A failed upload says so only on the Photos page.** With nothing still uploading the switch's ring goes, so someone on Details or elsewhere in the app isn't told until they open Photos. Builds 3 says uploads "say so if one fails". No board draws a notice off the page.
- `lib/features/photos/viewer/photo_viewer_view.dart` is 647 lines and `lib/features/event/event_screen.dart` 726. Both are inside the limit of 1,000 and both do several jobs. Split when next touched.
- `PhotoAmounts.chatCardColumns` has no user yet: it is `photos-2` Part A's.

## Done-when checks

"Passed" means in the tests on `dev`. No line has been run on real phones or against the real Storage.

1. **A member adds photos and another sees them within a few seconds, during and after.** Passed on the server (`event_photos_test.sql`: before, during and after the event; the table is live) and in the app on fakes (`event_photos_page_test.dart`, `event_photo_adding_test.dart`). **Not run:** two phones (phone step 2).
2. **Someone outside the event's circle can't see or fetch its photos.** Passed: `event_photos_test.sql` and `photo_album_test.sql`, and the close's audit as another group's member, a member of no group, a guest from outside, someone the event isn't for, a leaver, a blocked pair and signed out: no rows, no album and no files for any. **Not run:** the real Storage, which the stand-in here only imitates (phone step 6).
3. **A free group can't upload, by the server's rule.** Passed: the function refuses (RD100) and Storage's rule refuses the raw upload, for a free group, a lapsed one and a one-off. **Not run:** the real Storage.
4. **The album lists every event with photos, newest first, and the year jump works.** Passed: `photo_album_test.sql`, `photo_album_screen_test.dart`, `album_year_jump_test.dart`. **Not run:** phone step 5.
5. **Removing a photo removes its files.** Passed bar the real Storage: the row goes and both files are listed for deletion (`event_photos_test.sql`), and `clear-photos` deletes them in its own tests. **Not run:** staging's bucket (phone step 4.6).
6. **Screens match their boards, light and dark, and the motions play, with Reduce Motion crossfades.** Passed: 76 goldens for the 38 screens, each compared with its board by eye by the Join, and the motions' tests. The removed photo's gap under Reduce Motion was the one miss, fixed by the close (Z1). Where the app still differs from a board is listed in `photos-1-join.md`. **Not run:** how the motions feel (phone steps 1, 3 and 9).
7. **A measured photo size is written in the part note.** Passed: about 0.5 MB a photo with its small copy, against the estimate of 0.7 (`photos-1-part-a.md`), from 58 sample photographs. **Not run:** photos off a phone (Z4).
8. **Swiping and tapping the switch both change page, the left edge still goes back, and a free group's upcoming event looks as it does today.** Passed: `event_pages_test.dart`, each by name, and the older event goldens are unchanged. **Not run:** phone steps 1 and 7.

## Checks at the close

On `dev` at `5640960`, with both pull requests in, Dec 27, 2026:

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 276 built boards, the tour's nine stops). `python3 scripts/selftest.py`: 174 of 174.
- `flutter analyze`: no issues.
- The whole `flutter test`: GitHub's run on that commit, all eight parts green, with the Android build, the Edge Function tests and "Migrations and access tests".
- The database tests, here, on a scratch Postgres 16 built from every migration: 0 of 114 files failed, 5,868 checks.
- The access audit (`rls-auditor`), on a copy of that database as each kind of person: every check passed; five low notes, above.
- The review (`reviewer`) of both pull requests against the plan: nothing from `photos-2` or the later list is built, every Builds line is there, no stand-in or doubled code was left by the Join, all 38 screens have their goldens and entries, and no tour stop's control moved. Two must-fixes, both fixed here.

On `photos-1/close` after the two fixes: `check_all.py` and `flutter analyze` clean; every test under `test/features/photos` and `test/features/event` and every board shot, 1,303 in all, pass, with no golden changed; the Crew, Group settings and photo core tests pass too. The new Reduce Motion test fails without the fix. GitHub runs the whole suite on the pull request.

**The tour.** No stop changes. The Album card on Crew is a candidate for the next pick (`docs/tour-pick.md`): it shows only once a Rounds+ group has a photo, and all nine places are taken, so the review's reading is that it wouldn't beat a stop.

## Where the next piece picks up

`photos-2` · More from the photos, from the same plan. It isn't started.

1. One small groundwork commit on `photos-2/more` (packages, routes, empty stand-ins), which Parts A, B and C start from.
2. Its boards (covers, the ask in the chat, the collage) go into `design/` from the Rounds · Photos canvas. Caleb's yes of Dec 25 was for "the approved Photos boards"; the Join copied only this piece's, so ask again or point at that yes.
3. Part C (the cover) changes most of Home, Events and the event form, so `places-1`, `menus-1` and anything else on those screens merges before it starts (Decided 13). A tested draft of free covers on the server is in the project's files under `sprints/v2/photos-2-cover-server/`.
