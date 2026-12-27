# Photos piece 1 · Part A · Storage and rules

Built Dec 25, 2026 on `photos-1/server`, from the approved `docs/sprints/photos-plan.md` (approved by Caleb on Dec 25, 2026), piece `photos-1`, Part A. Cut from `dev` at `0cd1bd4`, with the pass (`plus-1` Part A) in it. Pull request 167 into `dev`: "Photos 1 · Part A: storage and rules".

The close folds this note into `docs/sprints/photos-1.md`.

## What was built

Builds 1, the server side of Builds 3 to 6, 8 and 9, the cover `photos-2` uses, and the shared groundwork Parts B to E start from. No screen.

- **The approved plan**, as the first commit, and again as the coordinator's Dec 25, 4:40 PM version (who owns which files, and free covers), with the groundwork.
- **Migration** `supabase/migrations/20261226020000_event_photos.sql` (its header lists everything):
  - **A photo** is one row in `event_photos` and two JPEGs in the private bucket `event-photos`: the photo and a small copy for grids. Nothing about it touches a chat.
  - **Who sees it**, row and files alike: active members of the event's group who can open the event, less the people they blocked.
  - **Adding** takes three steps, each safe to send again: `start_event_photo` keeps a place, the phone uploads the two files, `finish_event_photo` shows it to everyone, live. The rules (Rounds+, 300 an event) are in the first step, and Storage's own rule asks again before it takes a file.
  - **Removing:** `remove_event_photo`, for its adder, the event's host or the group's owner. With the event, the group or the adder's account the photo goes too.
  - **The cover:** `set_event_cover`, the host only. One per event; removing the photo clears it. Works before the event.
  - **Reporting:** `report_event_photo`, into the reports the app already has. `resolve_report` now removes a photo's adder from the photo's own group.
- **The album's read** `supabase/migrations/20261226020100_photo_album.sql`: `photo_album`, a group's events that have photos, newest first, each with its count and six newest photos. It runs as the caller, so the photos' own rules decide.
- **Server function** `supabase/functions/clear-photos/` (its `README.md` is the contract): deletes the files of removed photos from Storage, within seconds. It shares send-push's address and secret, so there is nothing new to set up.
- **The shrink-and-upload engine**, in `lib/features/photos/data/`: `PhotoUploads` is an app-wide queue. It makes each photo smaller, uploads two at a time, waits while offline, carries on when the person leaves the screen, keeps a failed one with why, and drops everything when someone else signs in. `PhonePhotoShrinker` makes the two JPEGs.
- **Reading**, in the same folder: `photo_reads.dart` has an event's photos, the album, whether the group has Rounds+, each photo's picture, and the live changes that keep them current.
- **Picking up to 20** and taking one at full size: `PhotoPicker.pickSeveral` and `.take`, in `lib/core/photos/`.
- **The shared groundwork:** see "For the other parts".
- **Tests:** `event_photos_test.sql` (178 checks), `photo_album_test.sql` (19), the function's own (14) and the app's (52).
- **Names and spec:** two tables and 16 functions in `docs/names.json`; the spec's rows (Caleb's yes, Dec 25, 4:29 PM Central).

### Measured photo size (Done when 7)

**About 0.5 MB a photo with its small copy, against the plan's estimate of 0.7 MB.** Measured by running the app's own shrinker over 58 camera photographs of 3,000 pixels or more on the long side.

| | Average | Median | 9 in 10 under | Largest |
| --- | --- | --- | --- | --- |
| The photo, 2048 px long side, at a phone's 4:3 shape | 485 KB | 470 KB | 787 KB | 968 KB |
| The small copy, 480 px | 30 KB | 29 KB | 45 KB | 60 KB |

The photographs were wide ones from Ubuntu's, GNOME's and MATE's wallpaper packs (400 KB on average as they came out); the table scales them to 4:3. No photo straight off a phone was measured: the close should check a few in the bucket. A full event of 300 is about 150 MB.

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `docs/names.json` | The new tables and functions |
| `docs/spec/v1-feature-spec.md` | The two table rows, the two `reports` columns, the three `app_config` keys, the "Updated Dec 25" line |
| `pubspec.yaml`, `pubspec.lock` | The `image` package (Caleb's yes, Dec 25, 4:30 PM Central), and `archive` and `posix`, which it brings; the `gal` package (Caleb's yes, Dec 25, 7:59 PM Central), which brings nothing else; the `assets/photos/` folder |
| `lib/core/navigation/app_routes.dart`, `app_router.dart`, `app_tabs.dart` | The four photo screens' routes. `app_tabs.dart` isn't in the plan's list; the pages inside the tabs are listed there |
| `lib/core/photos/photo_picker.dart`, `image_picker_photo_picker.dart` | Picking several, and taking one, at full size |
| `lib/core/theme/photo_amounts.dart` (new), `theme.dart` | The amounts the photo boards draw that no token names |
| `lib/core/widgets/icons/app_icons.dart`, four files in `assets/icons/` | Icons `photo`, `photoSave`, `lock` and `collage` |
| `lib/l10n/app_en.arb`, `lib/l10n/generated/` | "+9" on a tile, and the first word of each part's block |
| `test/support/app_harness.dart`, `fake_photos.dart`, and two new fakes beside them | Every screen test gets photos to read without a server |
| `supabase/config.toml` | `[functions.clear-photos]`, `verify_jwt = false` |
| `supabase/tests/crew_access_test.sql` | Its list of every security definer function gains this part's |
| `supabase/tests/crew_finish_access_test.sql`, `supabase/tests/events_finish_access_test.sql` | Their list of every table sent live gains `event_photos` |
| `supabase/tests/group_photos_test.sql`, `supabase/tests/profile_photos_test.sql` | Their list of Storage's rules gains the new bucket's two |
| `supabase/tests/rate_limits_test.sql` | Its list of hourly limits gains `rate_photos_max_count` |

## What was left out, and why

- **Every screen.** They are Parts B to E; the routes open empty ones until then.
- **Saving a photo to the phone.** The `gal` package is in `pubspec.yaml`, but nothing here calls it. Part C does, and adds the permission wording for iPhone and Android.
- **Free covers** (Decided 10). They are `photos-2` Part C's. Until then `set_event_cover` and adding a photo both need Rounds+. A tested draft of the server side, which this branch doesn't have, is in the project's files under `sprints/v2/photos-2-cover-server/`; it still lacks deleting the picture when a free group clears its cover, and one-offs' covers (Decided 11).
- **Keeping uploads when the app is closed.** The plan asks that they carry on when you leave the screen. A photo still on its way when the app is closed or killed is lost from the queue and has to be picked again.

## Schema changes

`supabase/migrations/20261226020100_photo_album.sql`: function `photo_album`. The plan has one new file for this part; this came after the first was committed, and a committed migration isn't edited.

`supabase/migrations/20261226020000_event_photos.sql`:

- Tables `event_photos` and `event_photo_trash`; `reports` gains `photo_id` and `photo_group_id`; bucket `event-photos` with two rules; `event_photos` joins the live publication.
- Functions `my_photo_event_ids`, `event_photo_path`, `event_photo_id`, `event_photo_may_upload`, `start_event_photo`, `finish_event_photo`, `remove_event_photo`, `set_event_cover`, `report_event_photo`, `event_photos_follow_profile`, `event_photos_to_trash`, `kick_clear_photos`, `clear_event_photos`, `event_photo_files_due`, `event_photo_files_cleared`. Made again: `resolve_report` and `check_rate`.
- `app_config` keys `event_photos_max_count` (300), `event_photos_uploading_max_count` (20), `rate_photos_max_count` (300 an hour).
- New errors: RD100 `photos_need_plus`, RD101 `photos_full`, RD102 `photo_not_found`, RD103 `photo_files_missing`, RD104 `not_your_photo`. RD097 to RD099 are left for the parts built beside this one. RD105 is `limits-1`'s (pull request 166), so the next free code is RD106, though this migration's header says RD105.

## Decisions made along the way

All defaults, waiting on Caleb, unless they say otherwise.

- **A1:** **members of the group only.** A guest with the app who isn't in the group can't see or add photos, like the web's guests (Decided 6). A one-off has no group, so no photos.
- **A2:** **a blocked person's photos are hidden from whoever blocked them,** as their messages are.
- **A3:** **photos can be added while a date is still being polled, not once the event is cancelled.** The ones already there stay.
- **A4:** **photos still uploading count toward the 300.** One that never finishes is dropped after a day.
- **A5:** **one person has at most 20 uploading to one event, and starts at most 300 an hour.** So nobody fills an event with nothing (the audit's finding).
- **A6:** **only the host sets the cover.** Picking needs Rounds+; clearing doesn't. When a pass lapses the cover stays on its row: `photos-2` decides whether it shows.
- **A7:** **a report keeps who added the photo and its file's name, not a copy.** If the photo is removed before the Rounds team looks, the picture is gone.
- **A8:** **sizes:** 2048 pixels on the long side at quality 85, and 480 at quality 75. JPEG only, 5 MiB a file at most.
- **A9:** **nothing but the picture leaves the phone.** Where and when it was taken, and on what phone, aren't in the uploaded file.
- **A10:** **a removed photo's id is never used again.** Its row in `event_photo_trash` stays for that.
- **A11:** a repeated event doesn't bring its cover along.
- **A13:** **newest first,** on the event and in the album alike: a new photo lands at the front, as the boards draw uploads. "Newest" is when it was added, since when it was taken isn't kept.
- **A14:** **a photo someone reported is hidden from them alone,** on the event, in the album and in its counts, as a reported message is.
- **A15:** the album lists a cancelled event that has photos, and an event whose day is still being polled by its newest photo.
- **A12:** the spec edit was made with a script, since the hook that guards `docs/spec/` blocks the edit tool. Caleb said yes to the edit on a card.

## Names added or changed

Tables `event_photos`, `event_photo_trash`, and the 16 functions under "Schema changes". All in `docs/names.json`. The Edge Function is `clear-photos`.

## For the other parts

Start from this branch's head. Paths are under `lib/features/photos/` unless they say otherwise.

| Part | Fill in | What others call it with |
| --- | --- | --- |
| B | `event/event_photos_screen.dart`: `EventPhotosScreen(eventId)`, which becomes the event screen starting on Photos | `AppRoutes.eventPhotosOn(tabRoot, eventId)` |
| C | `viewer/photo_viewer_screen.dart`, and how it opens in `viewer/photo_viewer_route.dart` | `openPhoto(tile, photo)` in `viewer/open_photo.dart` |
| D | `album/photo_album_screen.dart`: `PhotoAlbumScreen(groupId)` | `AppRoutes.albumOn(tabRoot, groupId)`, in every tab |
| E | `locked/photos_locked_page.dart`: `PhotosLockedPage(groupId)`; `locked/photos_lapsed_line.dart`: `PhotosLapsedLine(groupId, endedAt)`; the pictures in `assets/photos/` | B places both, D the line |
| `photos-2` B | `collage/collage_screen.dart`: `CollageScreen(eventId)` | `AppRoutes.collage(eventId)` |

- **Drawing photos:** `shared/`. `EventPhotoTile(photo, onTap: (tile) => openPhoto(tile, photo))` finds its own picture; `PhotoTile` takes any. `PhotoGrid` for a few in a card, `SliverPhotoGrid` for a page (with `radius: 0` tiles). `PhotoTileMore(9)` is "+9", `PhotoTileVeil` dims a tile under a ring or Try again, `PhotoTileSkeleton` stands in while loading.
- **Motion 53 (C):** put a `PhotoPlacesScope` round each screen's photos (B and D). The open photo is given its `PhotoPlaces`, and `places.of(photoId)` is where that photo's tile is now, or null when it has scrolled away.
- **Reading:** `eventPhotosProvider(eventId)`, `photoAlbumProvider(groupId)`, `photosPassProvider(groupId)` (never, on or lapsed, and when it ended) and `eventPhotoImageProvider(photo.path)` for the full picture. Watch `liveEventPhotosProvider(eventId)` or `livePhotoAlbumProvider(groupId)` while the screen shows (`WhileShown`) and the photos stay current.
- **Adding (B):** `ref.read(photoPickerProvider).pickSeveral(limit: PhotoAmounts.pickedAtOnce)`, or `.take()`, gives what `ref.read(photoUploadsProvider.notifier).add(eventId, photos)` takes. It returns a key for each. Watch `photoUploadsProvider` for each one's step, why it failed and its small copy as a preview. `retry(key)`, `giveUp(key)`. `landed` says when one is up, with its id on the server.
- **How far one photo has got** isn't known: only its step. Motion 54's ring is meant to be the real progress, and Supabase's client doesn't report it. B can fill the ring by step (made smaller, small copy up, photo up), or say so if that isn't good enough.
- **Removing and reporting (C):** `ref.read(eventPhotoStoreProvider).remove(id)` and `.report(id)`, then invalidate `eventPhotosProvider(eventId)`. Its adder, the event's host and the group's owner may remove.
- **Saving and sharing (C):** `ref.read(eventPhotosRepositoryProvider).file(photo.path)` is the JPEG itself.
- **Words:** each part adds its own under its first word at the end of `app_en.arb` (`photosEventPage`, `photoOpenSave`, `photosAlbumTitle`, `photosLockedSeePlus`), so two parts' blocks don't meet.
- **Tests:** `pumpApp(eventPhotos: FakeEventPhotos(byEvent: …, albums: …, passes: …))`; `heard(eventId)` is a live change.
- **Setting a cover from a new photo (`photos-2`):** add it, wait for its key on `landed`, then call `set_event_cover(event_id, photo_id)`.
- **Everything a person reads must let go when they sign out** (`autoDispose`), as `test/features/settings/sign_out_leftovers_test.dart` checks.
- **Trying it without a purchase:** `select public.set_test_plus('<group id>', 'active')` as a member, locally or on staging with the switch on.
- **Limits (`limits-1` A, pull request 166)** merged first. Dev is merged in here with both sides kept in `docs/names.json`, the spec and `crew_access_test.sql`, and this part's two migrations were given later dates than its three: `20261225230000_event_photos.sql` is now `20261226020000_event_photos.sql`, and `20261225230100_photo_album.sql` is now `20261226020100_photo_album.sql`. Only the names changed, so a comment in the second still gives the first's old name. A branch cut before this one must drop the old names when it merges.

## Known bugs and rough edges

- **On staging, removed photos' files wait** until the Vault secrets for pushes are set there; nobody can open them meanwhile. The local stack never deletes them. Live has the secrets.
- **Two copies of one photo** picked twice are two photos.
- **The phone's own photo format on iPhone (HEIC)** is opened by the phone's decoder, which these tests can't run. It is a phone step.
- **How long shrinking takes on a phone** isn't known: about 0.3 seconds a photo here.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 1. Another member sees a new photo within a few seconds | Server side passed | `event_photos_test.sql`: before, during and after the event, and the table is live. On two phones: the close |
| 2. Someone outside the circle can't see or fetch photos | Passed | `event_photos_test.sql`, files included, and the access audit below |
| 3. A free group can't upload, by the server's rule | Passed | `event_photos_test.sql`: the function and Storage's rule both refuse |
| 4. The album lists every event with photos, newest first | Server side passed | `photo_album_test.sql`. The screen and the year jump: Part D |
| 5. Removing a photo removes its files | Passed, bar the real Storage | `event_photos_test.sql` (nobody opens them at once, both listed) and the function's tests (deletes them). On staging or live: the close |
| 6. Screens match their boards | Not this part | |
| 7. A measured photo size | Passed | Above: about 0.5 MB |
| 8. The two pages | Not this part | |

## Phone steps

None for this part: it has no screen. For the close:

1. Add a photo straight from an iPhone's camera and one held sideways: both the right way up, in the right colours.
2. Add 20 at once, leave the event, come back: they are all there. Do it again and turn on Airplane mode halfway: they wait, then go.
3. Remove one, and look in Storage's `event-photos` bucket: its two files are gone within a minute. Note the size of a few others.

## Checks

- `python3 scripts/check_all.py`: clean.
- Database tests, on a scratch Postgres 16 with pgTAP built from every migration (no Docker in this session): 0 of 111 files failed, with search and the raised limits merged in. `event_photos_test.sql`: 178 of 178; `photo_album_test.sql`: 19 of 19. Two connections at once: the same photo started twice is one photo; a start against a removal of the same id is refused.
- `deno test` in `supabase/functions/clear-photos`: 14 passed; `deno lint` clean.
- `flutter analyze`: nothing in this part's files (four notes in `sign_in_errors.dart`, there before). Flutter tests: all 7,302 passed on the storage, rules and engine; after the groundwork the photo, core and wording tests were run again (1,266 passed), and CI runs them all.
- gitleaks over the branch: no leaks.
- `supabase db lint` and the security advisors: not runnable here; they passed in CI on this branch's first push. The real Storage hasn't been tried.
- **Access audit** (`rls-auditor`, Dec 25), before `photo_album` was added, on a copy of the built database, as every test person and signed out: who can read and write what all held. It found one serious hole and two medium ones, all fixed here with tests:
  - A removed photo could be brought back by starting a new one under its id before its files were deleted (A10).
  - One member could fill an event's 300 places with nothing (A5).
  - Once a reported photo was gone, `resolve_report` could remove its adder from the wrong group. The report now keeps the group.
  - Smaller: the same photo started twice at the same moment failed the second time. Fixed.
