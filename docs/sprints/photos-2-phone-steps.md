### Steps on real phones · Photos piece 2

Photos piece 2 ("More from the photos") gives every event a cover the host picks, asks for photos in the event's chat the morning after, keeps a Rounds+ group's event chats for 30 days, and makes a collage to share. The tests prove the rules, and every screen has its goldens, light and dark. No line below has been run on a phone. These steps cover what only phones and the real server show: the push at 10 AM, two people live, the phone's own picker and share sheet, how sharp the collage is, and how the motions feel.

About 25 minutes, and one check the next morning.

**Before you start**

1. Two phones on a build of `dev` with the Photos 2 close in it, against staging. Below they are Sam (hosts the events) and Alex (a member).
2. **The server goes first.** Staging's last migration has to be `20261228200000_photo_ask_members_only.sql` or later. Without this piece's migrations the app says it can't read the group's limits.
3. Staging's test switch on (`docs/RELEASES.md`, "Staging, before the first test"). Then two groups with both of you in: one that never had Rounds+, and one given it with `select public.set_test_plus('<group id>', 'active');` as a member, in the SQL editor.
4. For step 3, the Vault secrets for pushes (`send_push_url`, `send_push_secret`), notifications allowed on both phones, and a build that calls itself 2.0.0 or later: phones below that get the card and no push (A3).
5. In the Rounds+ group: a past event Sam hosted with at least seven photos, an upcoming one, and an event today that you both say Going to, for step 3.
6. Do steps 1 and 5 once in dark: Settings, Appearance, Dark.

**1. A cover in a free group (Done when 4, Motions 59, 61 and 62).**
1. As Sam in the group without Rounds+, open an event you host that hasn't happened, tap More, then Event cover. The phone's photos open. Pick one: it is across the top at once, with a ring until it is up.
2. Go to Home. The event has the picture on its card. Tap the card: the picture grows to the top of the event without stretching or blinking. Go Back: it shrinks into the card. On Events the same event has a small one at the end of its row.
3. On Alex's phone, have that event open. Change the cover on Sam's: Alex's changes by itself within a few seconds.
4. On Sam's phone turn on Airplane Mode and change the cover. The ring stays. Turn it off: the cover goes up by itself.
5. Start a new event and tap Add on Event cover. The picture pops into the row and Add becomes Change. Send it: the event opens with the cover on top.
6. Look at the phone's clock and battery over a dark cover and over a light one. Can you read them on both?
7. Nothing on the way said Rounds+, and the group has no album.

**2. A cover in a Rounds+ group (Done when 4 and 5).**
1. Open the past event's Photos, open a photo, tap More, then Make it the event cover. It flies to the top of the event.
2. Scroll the event down and back up. The picture goes away under the bar and comes back smoothly. Pull down: the mark shows below the status bar.
3. As Sam, More, Event cover, on the past event: the picker opens with the event's photos. Pick one and leave the picker open. On Alex's phone remove that photo, if Alex added it: it leaves Sam's grid, and the pick goes back to the old cover.
4. Remove the photo that is the cover: the event, Home and Events lose the cover too.
5. If the group's last event was in the last seven days and has photos, Home shows it under "Last weekend", with See photos.

**3. The ask, the morning after (Done when 1, Motion 57).** The day after the event you both said Going to:
1. At 10 AM a push asks for photos on both phones. Tap it: the event's chat opens with the card, "Got photos from last night?" for an evening event.
2. Tap Add photos and pick two. The card turns into the count with the photos in it, and the chat has no new message.
3. Have the chat open on the other phone while you add one more: it pops into the card.
4. Tap See all: the event's photos open. **Tap Back: it goes to the tab, not the chat (A10). Is that all right?** It is the default most worth your look.
5. The event in the free group had no ask.

**4. Thirty days (Done when 2).**
1. In the Rounds+ group's event chat the line at the top counts from 30 days. In the free group's it counts from 7.
2. Open the Rounds+ group's event from between 8 and 30 days ago, if it has one: its chat is still there.

**5. The collage (Done when 3, Motion 58).**
1. On the past event's Photos, Collage is beside Add. Tap it, then six photos. Each gets its number, and the rest fade back. Tap one of the six: the numbers after it close up. Pick another.
2. Tap Next. The photos glide into the collage, with the event's name, its date and the Rounds mark under them.
3. Tap Big one, then Prints. The photos move to their new places, and the first one you picked is the big one.
4. Tap Share. The phone's share sheet opens with the picture. Send it to yourself and open it: it is sharp, and the same as on the screen. Do this on the oldest phone you have, with six photos straight off a camera.
5. Make one with a single photo, and one with three.
6. Open an event still to come: there is no Collage button.

**6. After Rounds+ has ended.**
1. Run `select public.set_test_plus('<group id>', 'lapsed');`. The past event's More has Event cover and no Make a collage, and its Photos page has no Collage and no Add.
2. Set it back with `'active'`.

**7. Big text and Reduce Motion.**
1. Set the text size to the largest. Home, the event with its cover, the ask card and the collage: nothing is cut, and the card's buttons go one under the other.
2. Turn on Reduce Motion and do steps 1.2, 2.1 and 5.1 to 5.3 again: things fade, and nothing grows or flies.

**What to tell me afterwards**

- Anything that looked wrong, by step number.
- Your answer on Back from See all (3.4) and the clock over a cover (1.6).
- Which of the defaults in `docs/handoff/open-questions.md`, under Photos piece 2, you want changed.
