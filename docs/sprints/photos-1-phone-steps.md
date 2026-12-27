### Steps on real phones · Photos piece 1

Photos piece 1 ("Event photos and the group album") gives an event a second page, Photos, beside Details; lets everyone in a group with Rounds+ add photos to it before, during and after the event; opens any photo full screen to save, share, remove or report; and gathers every event's photos in one album for the group. A group that never had Rounds+ sees a locked Photos page on past events, and a group whose Rounds+ has ended keeps its photos and can't add more. The tests prove the rules and every screen has its goldens, light and dark. No line below has been run on a phone, and nothing here has touched the real Storage yet. These steps cover what only phones and the real server show: a photo straight off a camera, two people live, the files really going when a photo is removed, the phone's own picker, camera, save prompt and share sheet, and how the motions feel.

The steps come from each part's note (`photos-1-part-a.md` to `photos-1-part-e.md`) and the Join's (`photos-1-join.md`), in the order that is quickest to walk. The short list in pull request 171 is the same walk, cut down.

**Before you start**

1. Two phones on a build of `dev` from Dec 27 or later (pull requests 167 and 171 in it), against staging, in the same group. Below they are Sam (the group's owner), Jordan (the event's host) and Taylor (a member). Two phones are enough: sign in as whoever the step names.
2. Staging has the two migrations and the `clear-photos` function since the merges. Check its test switch is on (`docs/RELEASES.md`, "Staging, before the first test"), then give the group Rounds+ without buying: `select public.set_test_plus('<group id>', 'active');` as a member, in the SQL editor.
3. For step 4, staging needs the Vault secrets for pushes (`send_push_url`, `send_push_secret`; `docs/RELEASES.md`). Without them a removed photo's files wait in the bucket, though nobody can open them.
4. The group needs a past event and an upcoming one, both hosted by Jordan. For step 5 it needs photos on events in two different years: add a photo to any older past event the group has.
5. A second group that never had Rounds+, with a past and an upcoming event, for step 7.
6. Do steps 1, 5 and 7 once in dark: Settings, Appearance, Dark, then back to Automatic.

**1. The event's two pages (Done when 8, Motion 60).**
1. As Taylor, open the past event. The Past pill sits beside the title, on its line. Swipe to Photos and back. Tap each half of the switch. On Details, swipe in from the left edge: it goes back to the list.
2. Scroll the Photos page: the heading fades away, the switch stays under the top bar, and the bar takes the event's name and a "+".
3. Open the upcoming event: it has the two pages too, and Photos says nothing has been added yet.

**2. Adding photos (Done when 1, Motion 54).**
1. On the past event's Photos, tap Add, then Choose photos, and pick ten. Every tile shows its picture at once under a ring, they go up two at a time, and each pops in as it lands. Swipe to Details meanwhile: the Photos half of the switch carries a small ring.
2. On the second phone, as Jordan, have the same event's Photos open: the photos arrive within a few seconds, with no pull down.
3. Add 20 at once, leave the event while they upload, and come back: they carried on and are all there.
4. Turn on Airplane Mode and add two more: they wait under a clock, with their pictures. Turn it off: they go up by themselves.
5. Tap Add, then Take a photo: the phone's camera opens, and the photo lands on the page. Take one with the phone held sideways.
6. Add one photo straight from the iPhone's camera roll that was taken on that iPhone (its own format, HEIC). It and the sideways one show the right way up, in the right colors. This is the one thing no test could run.
7. Add a photo to the upcoming event, and to an event that is on today if you have one.

**3. One photo open (Motions 53 and 55).**
1. As Taylor, tap a photo in the middle of the grid. It grows out of its tile, then the bar and the buttons fade in. Who added it and when is under it.
2. Swipe left and right: the next photo slides in with a gap, and "2 of 12" and the name change.
3. Pinch in and out. Double tap, drag the zoomed photo around, double tap again. Tap once: the controls go. Tap again: they come back.
4. Pull the photo down slowly a little and let go: it settles back. Pull it down far and let go: it carries on into its tile in one move, with no pause and no jump back to full size. Flick it down quickly from a short way: the same.
5. Swipe to another photo and tap Close: it lands on that photo's tile. Scroll the grid first so the tile is off screen, open and close again: it fades.
6. In light mode the open photo, its menu and its toasts stay dark, and the clock in the status bar is light over it. Open the three dots: the photo behind the menu dims dark.
7. On Android, the back gesture closes the photo the same way.

**4. Save, share, remove, report (Done when 5).**
1. Tap Save. The phone asks once, only to add photos. Allow it: the icon pops to a check, the button reads "Saved", "Saved to your phone" rises, and the photo is in the phone's Photos. Do this on the iPhone and, once there is an Android build, there too: a real save hasn't been tried on either.
2. Turn the permission off in the phone's Settings and tap Save on another photo: the sheet "Rounds can't save photos" shows, and Open Settings opens Rounds' page.
3. Tap Share: the phone's sheet shows the photo, named "Photo from" and the event's name. Send it to yourself and open it: the full photo.
4. As Taylor on Sam's photo, the three dots read "Sam's photo" and offer Report photo only. On Taylor's own: "Your photo", Remove photo only. As Jordan (host) and as Sam (owner) on someone else's: both.
5. As Taylor, tap Remove on your own photo, then Cancel: nothing changes. Remove again and confirm: it shrinks away, the grid says "Photo removed", and the other phone loses it within a few seconds.
6. In Supabase, open staging's Storage, bucket `event-photos`, the event's folder: the removed photo's two files are gone within a minute. While you are there, note the size of a few of the others: the part note measured about 0.5 MB a photo on sample pictures, none off a phone.
7. As Taylor, report Sam's photo: "Thanks. It's hidden for you while we look." It is gone for Taylor and still there for Jordan.
8. Open the same photo on both phones and remove it on one: the other closes and says "That photo was just removed".

**5. The album (Done when 4, Motion 56).**
1. Crew: the Album card sits under Crew chat, with four photos and the newest event's name. Tap it. Back reads "Crew".
2. Each event with photos is there, newest first, under its year. Tap the older year's pill: it fills and the list glides there. Scroll back up by hand: the newer year fills again.
3. Tap an event's name: its Photos page opens, and Back returns to the album at the same place. Tap a photo in the album: it opens full screen.
4. Group settings: the Album row sits above Mute this group, with the count. Tap it. Back reads "Group settings".
5. Add a photo to an event, go to Crew and pull down: the Album card's count changes.

**6. Someone outside the event (Done when 2).**
1. Make an event for only some of the group (Who's it for) and add a photo to it as someone in it. As a member it isn't for, the album doesn't list that event, and the Album card's count leaves its photos out.
2. As someone who isn't in the group at all, nothing of the group's photos shows anywhere.

**7. A group without Rounds+ (Done when 3 and 8).**
1. In the second group, open the upcoming event: no switch, exactly as it looks today.
2. Open the past event and swipe to Photos: one card with the Rounds+ pill, three sample pictures under a padlock, "Keep this night's photos" and how many of you one pass covers, counted right. There is no Add anywhere.
3. Tap See Rounds+: Group settings opens. (The Buy screen replaces this when it is built.)
4. Crew has no Album card and Group settings has no Album row.

**8. After Rounds+ has ended.**
1. In the first group, run `select public.set_test_plus('<group id>', 'lapsed');`. Open the past event's Photos and the album: a sunny line reads "Rounds+ ended on" and today's date, the photos still open and save, and there is no Add.
2. Tap Renew: Group settings opens.
3. Open a past event that has no photos: the locked card. Open an upcoming event with none: no Photos page.
4. Set it back with `'active'` when you are done.

**9. Small phones, big text, Reduce Motion (Done when 6).**
1. Set the text size to the largest, on the smallest phone you have. An event's two pages, the Photos page, the open photo (the bar, the name, Save and Share), the album and the locked card: nothing is cut. A date poll on an event with Photos can still be voted on. In the album the title scrolls away and the year pills stay.
2. Turn on Reduce Motion (iPhone: Settings, Accessibility, Motion). Turn the event's pages: they fade. Open and close a photo: a quick fade, nothing flies; a pull down closes it without the photo following. Tap a year in the album: the list fades to it with no slide. Remove a photo: the grid closes the gap with a jump, which is known (the board wants a fade).

**What to tell me afterwards**

- Anything that looked wrong, by step number.
- The sizes from step 4.6.
- Which of the defaults in `docs/handoff/open-questions.md`, under Photos piece 1, you want changed. The ones you will have seen on the way: the ring fills in steps (2.1), an upload is lost if the app is closed (2.3), "Keep this night's photos" on a daytime event (7.2), See Rounds+ and Renew leaving the event for Group settings (7.3, 8.2).
