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
4. **Event cover:** the host picks one photo as the face of an event, shown on its row and at the top of its screen. **Upcoming and current events get covers too, on Home and on the event screen (Caleb, Dec 25, 3:59 PM: "i like this idea alot").** For an event with no photos yet, the host picks the cover from their phone's library; it counts as the event's first photo. The host sets it when making or editing the event, or from a photo already on the event. Home's Up next card gets a large cover; other upcoming rows on Home and Events get a small one, so the lists stay short; the event screen shows it at the top before, during and after. A card with a cover opens as cards do today (Motion 14), fitted with its picture (Motion 61). As drawn, all defaults until Caleb approves the canvas: the small picture sits at the end of a row, so rows keep their height; Up next reads On now while the event is on; the new and edit event forms get an Event cover row under Add to this event; after picking, the host drags the picture into place and sees it on Home and in a row (Motion 62); scrolling the event folds the cover away; a failed upload shows Try again to the host only; removing a cover keeps the photo.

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
9. Covers are part of Rounds+, like the rest of photos; a free group's events look as they do today. Covers on upcoming events need boards for Home's Coming up rows and the event screen, with and without a cover (my defaults; Caleb's call is only that upcoming and current events get covers on Home and the event screen).
8. "A year ago today", photos on the birthday card, Wrapped and the yearbook are later.
9. The event is two pages, Details and Photos, and photos can be added while it's on (Caleb, Dec 25, 3:20 and 3:22 PM). Defaults, not confirmed: an event opens on Details; the ask, the album and Home's See photos open it on Photos; the Photos page is there from the day the event is made; the switch is the one the Events tab has (`AppViewSwitch`), with the photo count.

## Parts

| Part | What it builds | Branch | Starts after |
| --- | --- | --- | --- |
| `photos-1` A | Storage, tables, rules, the shrink-and-upload engine. Own pull request | `photos-1/server` | `plus-1` A in `dev` |
| `photos-1` B | The event's two pages (Motion 60), its Photos page and adding | `photos-1/event-photos` | A pushed, boards approved |
| `photos-1` C | One photo open, save, share, remove, report, the two motions | `photos-1/viewer` | A pushed, boards approved |
| `photos-1` D | The group album | `photos-1/album` | A pushed, boards approved |
| `photos-1` E | Locked and lapsed states | `photos-1/locked` | A pushed, boards approved |
| `photos-1` Join | Merges B to E, board shots, one pull request "Photos 1 · Event photos and the album" | `photos-1/photos` | B to E pushed |
| `photos-1` Close | Full checks, RLS audit, review, phone steps | `photos-1/close` | merged |
| `photos-2` A | The ask in the event chat, the month, the last-call line (server and chat) | `photos-2/chat-ask` | `photos-1` in `dev`, boards approved |
| `photos-2` B | The collage | `photos-2/collage` | `photos-1` in `dev`, boards approved |
| `photos-2` C | The event cover | `photos-2/cover` | `photos-1` in `dev`, boards approved |
| `photos-2` Join and Close | One pull request "Photos 2 · More from the photos", then the close | `photos-2/more`, `photos-2/close` | A to C pushed |

B to E run side by side, as do `photos-2` A to C. The files each part owns are added when the boards are approved.
