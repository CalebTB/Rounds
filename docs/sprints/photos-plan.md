# Photos · the plan, with amendment 1

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from Caleb's calls of Dec 24 and 25.

**Amendment 1, approved by Caleb on Dec 27, 2026** ("approved", project chat, 4:13 PM Central), with the Decided list as written. Written that day by the thread that built the `photos-2` groundwork, after checking the plan against `dev` at `2a19d94`. It changes `photos-2` only: `photos-1` is built, merged and closed, and nothing about it changes.

**Depends on:** `plus-1` Part A in `dev` (the "does this group have Rounds+" check). Supabase is already on Pro.

## What amendment 1 changes

Nothing Caleb gets changes, except that one-off covers wait (point 6). The rest is who owns which files, so three threads can build side by side without meeting.

1. **The cover on the event moves to the files that draw the event's top.** `photos-1` built the heading, the top bar and the fold of the event's two pages in `lib/features/photos/event/event_pages*.dart`, after this plan was written. The plan gave that whole folder to Part B for one button. Part C now owns the four `event_pages` files, and Part B owns only the one file its Collage button goes in.
2. **Free covers get the files they change.** A free group's one picture goes through the upload queue and the store in `lib/features/photos/data/`, which no `photos-2` part owned. They are Part C's now.
3. **The 30 days are read where every group limit is read.** Since `limits-1` G (PR 178), what a group gets comes from the server's `group_limits` and `lib/core/config/group_limits.dart`. Part A owns that file's new field and makes the server function again.
4. **The boards are in `design/`,** copied by script from the canvas as Caleb approved it on Dec 25: 45 screens, their dark twins and Motions 57, 58, 59, 61 and 62. No part owned that. The groundwork did it on Dec 27, on Caleb's yes. See Decided 17.
5. **Menus are built in the bordered list** (Caleb, Dec 27), though the boards draw the older stacked boxes. Decided 14.
6. **One-off covers are not in `photos-2`.** They have no boards. Decided 15, which replaces Decided 11.
7. **A "Tour:" line,** which every plan carries since Dec 18: no change.
8. **A groundwork row in the table,** and what other work touches the same files.


## Piece `photos-1` · Event photos and the group album

**Goal:** everyone in a Rounds+ group can add photos to an event, and the group has one album of all of them.

**Needs boards (light and dark, with motions):** the event as two pages, Details and Photos (empty, a few, many, while the event is on), adding photos (pick, uploading, failed), one photo open (swipe, save, remove), the group album, the locked Photos page for a free group, the lapsed state. Motions: a photo opening from the grid and closing back, photos arriving while uploading, swiping between Details and Photos (Motion 60).

**Builds**

1. **Storage:** photos are kept apart from any chat, tied to the event. Each is made smaller on the phone before upload, with a small copy for grids. Only members who can open the event can see its photos.
2. **Photos on the event (changed by Caleb, Dec 25, 3:20 PM, after approval):** the event screen stays as it is today, and Photos is a second page beside it that you swipe to (Details and Photos), so the event screen doesn't grow longer. Photos can be added before and during the event as well as after (Caleb, Dec 25, 3:22 PM).
3. **Adding:** pick up to 20 at a time from the phone's library or take one. Uploads carry on if you leave the screen and say so if one fails.
4. **One photo open (Caleb, Dec 25):** tap a photo anywhere it shows, on the event or in the album, and it opens full screen, with pinch to zoom, swipe between, who added it and when, save to your phone, share. You can remove your own; the owner and the event's host can remove any.
5. **Past events too,** so the album isn't empty on the first day.
6. **The group album:** one screen, newest event first, photos under their event, with a jump by year. It shows only events you can open. Reached from the Crew tab and from Group settings.
7. **Free groups:** a locked Photos page on past events that shows what it would look like, using the pass's locked state.
8. **Lapse:** photos can be seen and saved, adding stops.
9. **Report a photo,** through the report flow the app already has.

**Done when**

1. A member of a Rounds+ group adds photos to an event and another member sees them within a few seconds, on both phones, while the event is on and after it.
2. A person outside the event's circle can't see or fetch its photos (RLS audit, storage rules included).
3. A free group can't upload, by the server's rule and not only by the screen.
4. The album lists every event with photos, newest first, and the year jump works.
5. Removing a photo removes its files.
6. Screens match their boards, light and dark, and the motions play, with Reduce Motion crossfades.
7. A measured photo size is written in the part note, to check the cost estimate of about 0.7 MB each.
8. Swiping and tapping the switch both change page, a swipe from the left edge still goes back, and a free group's upcoming event looks as it does today.

## Piece `photos-2` · More from the photos

**Needs boards:** covers on upcoming and current events (Home's Up next card and rows, Events' Upcoming rows, the top of the event screen, picking a cover on the create and edit event screens), the ask in the event chat, the "chat clears soon" line, the collage maker and its three layouts, the cover picker, a past event with a cover on Events and Home.

**Builds**

1. **The ask (Caleb, Dec 25):** the day after an event, its chat posts a card asking for photos, with an Add photos button. Photos added there go to the event's photos, not into the chat as messages.
2. **A month for Rounds+ event chats:** the chat clears 30 days after the event (free stays 7). Three days before, it says so and asks for last photos. Photos stay after it clears.
3. **Share a collage:** pick up to six photos from one event and get one picture with the event's name, date and a small Rounds mark, sent through the phone's share sheet.
4. **Event cover:** the host picks one photo as the face of an event, shown on its row and at the top of its screen. **Upcoming and current events get covers too, on Home and on the event screen (Caleb, Dec 25, 3:59 PM: "i like this idea alot").** For an event with no photos yet, the host picks the cover from their phone's library; it counts as the event's first photo. The host sets it when making or editing the event, or from a photo already on the event. Home's Up next card gets a large cover; other upcoming rows on Home and Events get a small one, so the lists stay short; the event screen shows it at the top before, during and after. A card with a cover opens as cards do today (Motion 14), fitted with its picture (Motion 61). As drawn and approved with the canvas (Dec 25, 4:30 PM): the small picture sits at the end of a row, so rows keep their height; Up next reads On now while the event is on; the new and edit event forms get an Event cover row under Add to this event; picking a picture is the whole step: it fills every space by itself from its middle, with no positioning (Caleb, Dec 25, 4:26 PM; Motion 62); scrolling the event folds the cover away; a failed upload shows Try again to the host only; removing a cover keeps the photo.

**Done when:** the ask posts once per event and only in Rounds+ groups; the chat clears on day 30 and the photos remain; a collage of one to six photos looks right in each layout; a cover shows wherever its board draws it; removing the cover photo clears the cover.

**Tour:** no change. Nothing new is a stop. Part C changes Home, which holds three stops' anchors (the bell and New event in `home_screen.dart`, the reply in `home_rsvp_card.dart`): they stay round the same controls.

**Not yet:** one-off covers (Decided 15), "A year ago today", photos on the birthday card, Wrapped and the yearbook.

## Decided

0. Tapping a photo opens it full screen, and anyone who can see a photo can save it to their own phone (Caleb, Dec 25, 2:48 PM).
1. No photos for free groups (Caleb, Dec 24). Kept as long as the group exists (his lean, Dec 24; cost is about $0.26 per GB a year).
2. No video, comments or tags in 2.0.
3. A quiet ceiling of 300 photos per event, against misuse.
4. Photos are not messages: the event chat shows the ask card and a count, and the photos live on the event.
5. Deleting an event or the group deletes its photos. A member who leaves keeps their photos in the group; deleting their account removes them.
6. Guests on the web can't add or see photos in 2.0.
7. The ask posts the morning after the event at 10 AM local, and only if the event had at least two people going.
10. **Covers are free for everyone (Caleb, Dec 25, 4:30 PM, card: "Approve, covers free for everyone").** Any group's host can pick a cover for an event, from their phone's library. In a free group the cover is the only picture the event holds: a new cover replaces the old one and removing it deletes the picture. With Rounds+ a cover counts as the event's first photo and removing the cover keeps the photo. The rest of photos stays Rounds+. The whole Photos canvas, covers included, was approved with the same press.
8. "A year ago today", photos on the birthday card, Wrapped and the yearbook are later.
9. The event is two pages, Details and Photos, and photos can be added while it's on (Caleb, Dec 25, 3:20 and 3:22 PM). Defaults, not confirmed: an event opens on Details; the ask, the album and Home's See photos open it on Photos; the Photos page is there from the day the event is made; the switch is the one the Events tab has (`AppViewSwitch`), with the photo count.
11. A one-off event has no group to hold a pass, so it gets a cover and no Photos page (my default, not drawn yet).
12. Until the Buy screen exists (`plus-1` B and C), `photos-1` E draws its own locked page from the Photos boards and "See Rounds+" opens Group settings.
13. `photos-2` C changes most of Home, Events and the event form, so `places-1` and anything else on those screens runs before or after it, never beside it.

**Added by amendment 1. 14 is Caleb's; 15 to 19 are defaults, and approving says yes to them. Any can change.**

14. **Every menu and sheet in `photos-2` is built with the one bordered list** (`AppMenuList`, `AppMenuRow`; Caleb, Dec 27, 11:35 AM Central). Six boards draw the older stacked boxes: `V2EventMenuUpcoming`, `V2EventMenuPast`, `V2CoverChange`, `V2FreeCoverChange`, `V2PhotoMenuCover` and `V2PhotoMenuCovered`. They are read for their rows, icons and words, not for the boxes.
15. **One-off covers wait for boards.** This replaces Decided 11. A one-off still gets no Photos page, and in `photos-2` it gets no cover either: nothing was drawn for it, and the one-off's screens are in no part's files. It becomes its own small piece once it has boards.
16. **Nothing in `photos-2` tells a free group about Rounds+** (Caleb, Dec 27). In a free group the ask, the month and the last call simply don't happen, the cover's menu has no "Use a photo from this event", and Home has no "Last weekend". Nothing is shown locked or labelled. The locked Photos page on a free group's past events is `photos-1`'s and already in `dev`; whether it stays is Caleb's open question from Dec 27, and this piece doesn't change it.
17. **The groundwork copied the boards into `design/`,** on `photos-2/more`, not the Join (Caleb, Dec 27, 2:46 PM Central: "Copy them now", on a card in the groundwork thread). A to C build from the repo. `design/INDEX.md` lists each board under "Photos piece 2 · More from the photos" with the part that builds it, as this amendment cuts them; the Join has nothing left to copy.
18. **Amounts:** each part puts the numbers its boards draw in one new file of its own in `lib/core/theme/` (`photo_ask_amounts.dart`, `collage_amounts.dart`, `event_cover_amounts.dart`), so no two parts add to `photo_amounts.dart`.
19. **The chat's two reads of its days.** The event chat finds how long it keeps in `chat_body.dart` and `chat_thread_controller.dart`, which are `limits-1`'s until PRs 187 and 188 are merged, and `search-1` C's after. Part A changes that one read in each, as its last step, on top of `dev` as it stands then. If either pull request is still open, A leaves the two reads to the `photos-2` Join and says so in its note.

## Parts

| Part | What it builds | Branch | Starts after | Files it owns |
| --- | --- | --- | --- | --- |
| `photos-1` A | Storage, tables, rules, the shrink-and-upload engine. Own pull request | `photos-1/server` | `plus-1` A in `dev` | `supabase/migrations/` (one new file) and its tests in `supabase/tests/`; `lib/core/photos/`; `lib/features/photos/data/` (new: models, repository, the upload queue, live changes); `docs/names.json`; the shared files below |
| `photos-1` B | The event's two pages (Motion 60), its Photos page and adding | `photos-1/event-photos` | A pushed, boards approved | `lib/features/photos/event/` (new: the Photos page, the grid, adding, uploading, failed); `lib/features/event/event_screen.dart`, `event_page.dart`, `past_event_page.dart`, `event_skeleton.dart`; `lib/features/events/event_navigation.dart` (opening an event on Photos) |
| `photos-1` C | One photo open, save, share, remove, report, the two motions | `photos-1/viewer` | A pushed, boards approved | `lib/features/photos/viewer/` (new: full screen, zoom, the menu, remove, report); `lib/core/share/` (sharing a picture); saving to the phone in `lib/core/photo_save/` (new); `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml` |
| `photos-1` D | The group album | `photos-1/album` | A pushed, boards approved | `lib/features/photos/album/` (new: the album, the year jump, its Crew card, its Group settings row); `lib/features/crew/crew_list.dart`; `lib/features/manage/manage_owner_body.dart`, `manage_member_body.dart` |
| `photos-1` E | Locked and lapsed states | `photos-1/locked` | A pushed, boards approved | `lib/features/photos/locked/` (new: the locked page with its sample pictures, the line after Rounds+ ends); `assets/photos/` (new: the sample pictures) |
| `photos-1` Join | Merges B to E, board shots, one pull request "Photos 1 · Event photos and the album" | `photos-1/photos` | B to E pushed | `docs/built-boards.json`, `test/board_shots/`, `test/goldens/`; any conflict between B to E |
| `photos-1` Close | Full checks, RLS audit, review, phone steps | `photos-1/close` | merged | `docs/HANDOFF.md`, `docs/handoff/`, the piece’s note in `docs/sprints/` |
| `photos-2` G | Groundwork: the cover's stand-ins, the new icons, the first word of each part's strings, and the piece's boards copied into `design/` (Decided 17). No pull request | `photos-2/more` | `photos-1` in `dev`. Built Dec 27, 2026 | `lib/features/photos/cover/` (the two stand-ins, which C fills in); `lib/core/widgets/icons/app_icons.dart` and `assets/icons/`; `lib/l10n/app_en.arb` and `lib/l10n/generated/`; `design/` for the 45 boards with their dark twins and the five motion boards, `INDEX.md` and `index.json`, copied by script from the canvas; its note `docs/sprints/photos-2-part-g.md` |
| `photos-2` A | The ask in the event chat, the month, the last-call line (server and chat) | `photos-2/chat-ask` | G pushed, this amendment approved | `supabase/migrations/` (one new file: the ask, the 30 days, the last call, and `group_limits` made again to give an event chat's days) and its tests, with the lists other tests keep of every definer function and every nightly job; `supabase/functions/send-push/`; `lib/features/photos/ask/` (new: the ask, count and last-call cards); in `lib/features/chat/`: `chat_card.dart`, `chat_card_view.dart`, `chat_card_words.dart`, `chat_rows.dart`, `chat_message.dart`, `chat_quote.dart`, `chat_clearing.dart`, and one read each in `chat_body.dart` and `chat_thread_controller.dart` (Decided 19); `lib/core/config/chat_limits.dart` and `group_limits.dart` (an event chat's days); `lib/features/chat_cards/chat_room_cards.dart`; `lib/features/event/past_event_chat.dart`; `lib/core/navigation/push_taps.dart`; `lib/features/inbox/`; `lib/core/theme/photo_ask_amounts.dart` (new); `test/support/fake_group_limits_repository.dart` |
| `photos-2` B | The collage | `photos-2/collage` | G pushed, this amendment approved | `lib/features/photos/collage/` (picking, the three layouts, sharing); `lib/features/photos/event/event_photos_page.dart` (its Collage button, beside Add) and nothing else in that folder; `lib/core/theme/collage_amounts.dart` (new) |
| `photos-2` C | The event cover | `photos-2/cover` | G pushed, this amendment approved | `supabase/migrations/` (one new file, dated after A's and after every one in `dev`: the cover, and a free group’s one picture) and its tests, with `event_photos_test.sql` and the lists other tests keep; `lib/features/photos/cover/` (the picture, the picker, its menu, its reads and writes); `lib/features/photos/viewer/` (Make it the event cover); `lib/features/photos/data/` (a free group's one picture in the store and the upload queue); in `lib/features/photos/event/`: `event_pages.dart`, `event_pages_bar.dart`, `event_pages_controller.dart`, `event_pages_layout.dart` (the cover over the event's two pages, and its fold); `lib/core/theme/event_pages_amounts.dart` and `event_cover_amounts.dart` (new); all of `lib/features/home/` and `lib/features/events/`; all of `lib/features/event_form/` but `where_sheet.dart`, which is `places-1` B's; in `lib/features/event/`: `event_screen.dart`, `event_page.dart`, `past_event_page.dart`, `event_host_menu.dart`, `event_skeleton.dart`; `lib/core/widgets/motion/card_open_route.dart`, `card_opener.dart`; in `test/support/`: `fake_event_photo_store.dart`, `fake_event_photos.dart`, `fake_events_repository.dart` |
| `photos-2` Join and Close | One pull request "Photos 2 · More from the photos", then the close | `photos-2/more`, `photos-2/close` | A to C pushed | `docs/built-boards.json`, `test/board_shots/`, `test/goldens/`; `lib/l10n/generated/`; any conflict between A to C, `test/support/app_harness.dart` and `docs/names.json` among them; then `docs/HANDOFF.md`, `docs/handoff/` and the piece’s note |

B to E run side by side, as do `photos-2` A to C. Each `photos-2` thread checks its list against `dev` first and says if they differ; the `photos-2` lists were checked against `dev` at `2a19d94` (Dec 27, 2026).

**How to read the last column** (added Dec 25, 2026, against `dev` at 7977ebe). A part changes only its own files, their tests under `test/` at the same path, and its own part note in `docs/sprints/`. Anything else it reads and leaves alone. "New" means the folder doesn't exist yet. When two parts of one piece need the same file, one owns it and the other hands over a widget or a call.

**Shared groundwork, made once before a piece's parts split off.** For `photos-1`, A adds it as its last push, so B to E start from it. For `photos-2`, it is one small commit on `photos-2/more`, and A to C start from that.

- `pubspec.yaml` and `pubspec.lock`: every new package both pieces need, so no part edits them. Picking several photos, making them smaller, saving to the phone. Also the line that adds `assets/photos/`.
- `lib/core/navigation/app_routes.dart` and `app_router.dart`: the routes for an event's Photos page, one photo, the album and the collage, each opening an empty screen in its part's folder.
- `lib/features/photos/shared/` (new): the photo tile and the grid the event, the album, the collage and the cover picker all draw with.
- Empty stand-ins with their names agreed. `photos-1`: open a photo (C), the locked page and the lapsed line (E, placed by B and D). `photos-2`: open the collage (B, called from C's past event menu), and the cover's picture and picker (C).
- `lib/core/theme/photo_amounts.dart` (new), its line in `theme.dart`, and any new icon.
- `lib/l10n/app_en.arb`: the one file every part adds to. Each part adds its words in one block at the end, under its own prefix: `photosEvent`, `photoOpen`, `photosAlbum`, `photosLocked`, `photosAsk`, `collage`, `eventCover`. The Join keeps every block and makes `lib/l10n/generated/` again.
- `docs/names.json` in `photos-2`: A and C each add only their own new names, and the Join keeps both. Their two migrations change different tables and functions, and C's is dated after A's.
- `test/support/app_harness.dart` in `photos-2`: each part adds only the lines for its own fakes, and the Join keeps them all.

## What the `photos-2` groundwork found already in `dev`

`photos-1` A built most of the list above for both pieces: the packages (`image`, `gal`), the collage's route and its empty screen (`AppRoutes.collage`, `CollageScreen`), the shared tile and grids, `PhotoAmounts.chatCardColumns` for the ask's row of four, and the Collage icon. So the `photos-2` groundwork is small: the cover's two stand-ins, the icons the boards add, and the first word of each part's strings. It adds no package, no route and no server piece. A and C each bring their own migration.

## What else is touching these files

| Work | Where it meets `photos-2` | What to do |
| --- | --- | --- |
| `places-1` B (not started) | `lib/features/event_form/where_sheet.dart` | C leaves that file alone |
| `search-1` B (pushed on `search-1/screen`, no pull request yet) | One line in `lib/features/events/events_screen.dart`, the glass | The second to merge keeps both |
| `limits-1` B (PR 188, open) | `supabase/functions/send-push/words.ts`, `push_words.json` and their tests | A adds its own words; the second to merge keeps both |
| `limits-1` B and C (PRs 187 and 188, open), then `search-1` C | `chat_body.dart`, `chat_thread_controller.dart` | Decided 19 |
| `limits-1` C, `search-1` C | "Chat clears 30 days after the event" on their boards | It reads as today until A is merged |
| Every piece | The ends of `design/INDEX.md`, `design/index.json`, `docs/built-boards.json`, `test/board_shots/board_shots.dart` and `lib/l10n/app_en.arb` | Keep both, `dev`'s first |
| The cover's server draft, `photos-2-cover-server/` in the project files | Written Dec 25 against the old folder `lib/features/event_photos/`, with a migration dated before today's | C carries it over to `lib/features/photos/data/` and gives the migration a new date. It still lacks deleting the picture when a free group clears its cover |
