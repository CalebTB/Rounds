# Photos · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026, from Caleb's calls of Dec 24 and 25.

**Depends on:** `plus-1` Part A in `dev` (the "does this group have Rounds+" check). Supabase is already on Pro.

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
| `photos-2` A | The ask in the event chat, the month, the last-call line (server and chat) | `photos-2/chat-ask` | `photos-1` in `dev`, boards approved | `supabase/migrations/` (one new file: the ask, the 30 days, the last call) and its tests; `supabase/functions/send-push/`; `lib/features/photos/ask/` (new: the ask, count and last-call cards); in `lib/features/chat/`: `chat_card.dart`, `chat_card_view.dart`, `chat_card_words.dart`, `chat_rows.dart`, `chat_message.dart`, `chat_quote.dart`, `chat_clearing.dart`; `lib/core/config/chat_limits.dart`; `lib/features/chat_cards/chat_room_cards.dart`; `lib/features/event/past_event_chat.dart`; `lib/core/navigation/push_taps.dart`; `lib/features/inbox/` |
| `photos-2` B | The collage | `photos-2/collage` | `photos-1` in `dev`, boards approved | `lib/features/photos/collage/` (new: picking, the three layouts, sharing); `lib/features/photos/event/` (its Collage button) |
| `photos-2` C | The event cover | `photos-2/cover` | `photos-1` in `dev`, boards approved | `supabase/migrations/` (one new file: the cover, and a free group’s one picture) and its tests; `lib/features/photos/cover/` (new); `lib/features/photos/viewer/` (Make it the event cover); all of `lib/features/home/`, `lib/features/events/`, `lib/features/event_form/`; in `lib/features/event/`: `event_screen.dart`, `event_page.dart`, `past_event_page.dart`, `event_host_menu.dart`; `lib/core/widgets/motion/card_open_route.dart`, `card_opener.dart` |
| `photos-2` Join and Close | One pull request "Photos 2 · More from the photos", then the close | `photos-2/more`, `photos-2/close` | A to C pushed | `docs/built-boards.json`, `test/board_shots/`, `test/goldens/`; any conflict between A to C; then `docs/HANDOFF.md`, `docs/handoff/` and the piece’s note |

B to E run side by side, as do `photos-2` A to C.

**How to read the last column** (added Dec 25, 2026, against `dev` at 7977ebe). A part changes only its own files, their tests under `test/` at the same path, and its own part note in `docs/sprints/`. Anything else it reads and leaves alone. "New" means the folder doesn't exist yet. When two parts of one piece need the same file, one owns it and the other hands over a widget or a call.

**Shared groundwork, made once before a piece's parts split off.** For `photos-1`, A adds it as its last push, so B to E start from it. For `photos-2`, it is one small commit on `photos-2/more`, and A to C start from that.

- `pubspec.yaml` and `pubspec.lock`: every new package both pieces need, so no part edits them. Picking several photos, making them smaller, saving to the phone. Also the line that adds `assets/photos/`.
- `lib/core/navigation/app_routes.dart` and `app_router.dart`: the routes for an event's Photos page, one photo, the album and the collage, each opening an empty screen in its part's folder.
- `lib/features/photos/shared/` (new): the photo tile and the grid the event, the album, the collage and the cover picker all draw with.
- Empty stand-ins with their names agreed. `photos-1`: open a photo (C), the locked page and the lapsed line (E, placed by B and D). `photos-2`: open the collage (B, called from C's past event menu), and the cover's picture and picker (C).
- `lib/core/theme/photo_amounts.dart` (new), its line in `theme.dart`, and any new icon.
- `lib/l10n/app_en.arb`: the one file every part adds to. Each part adds its words in one block at the end, under its own prefix: `photosEvent`, `photoOpen`, `photosAlbum`, `photosLocked`, `photosAsk`, `collage`, `eventCover`. The Join keeps every block and makes `lib/l10n/generated/` again.
- `docs/names.json` in `photos-2`: A and C each add only their own new names, and the Join keeps both. Their two migrations change different tables and functions, and C's is dated after A's.
