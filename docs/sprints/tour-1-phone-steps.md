### Steps on real phones · Tour piece 1

Tour piece 1 ("A first look around") offers someone who has just started or joined their first group a short tour, once, and adds Take the tour to Settings. The tests prove the memory, the rule, the gate's two doors, the offer, the tip and the nine stops, and the board goldens guard the look. The join and the close had no Mac; Caleb walked it on an iPhone simulator on Dec 18, and his one note is fixed in PR 122 (merged): the offer now rises 1.5 seconds after Home shows, over "You're in". Run these on a build from `dev` after that merge.

Nothing in this piece is on the server, so any build of `dev` works, against staging or the local stack. The tour reads only the phone: a fresh install, or signing out (which forgets the tour for that person), makes someone new again.

**Before you start**

1. A real iPhone and a real Android phone with a build of `dev` that has PR 120 in it.
2. Two accounts that have never been in a group (new sign-ups work), and one existing group (Sam's, or any of yours) with at least one upcoming plan that the joiner hasn't answered.
3. An invite link and a code for that group, from Crew on another phone.

**1. Starting a first group (Done when 1, 7, 9).** On the iPhone, as a new person:

1. Sign in, set up your profile, and start a group.
2. Home arrives and "You're in" shows. About a second and a half after Home shows, while the toast is still up, Home blurs and the offer rises; the toast slides away under the blur. It reads "NEW TO ROUNDS" in coral with the compass, "Take the tour", the X, a small drawing of a tip, "A quick look around", a line naming your group and Settings, Show me, then a plain Not now. Check it in light and dark.
3. Tap Show me. The window drops, the screen dims and the first spot's coral ring pops in round the group selector, with the tip rising below it.
4. Tap Next through the stops. As a starter alone you get six: the group selector, the bell, New event, the Events tab, the Crew tab, the Money tab. The dots count six. The tour switches tabs by itself, with the tab bar's crossfade.
5. The last stop, the Money tab, has Done and no Skip. Tap Done: the dim, ring and tip fade out together and you are left on the Money tab.
6. Quit Rounds and open it again from its icon: no offer. Once more: no offer.

**2. Joining a first group by link, with the app closed (Done when 2, 9).** On the Android phone, as the other new person:

1. With Rounds quit, open the group's invite link. Rounds opens, you sign in and set up, and join.
2. The offer rises about a second and a half after Home shows, over "You're in".
3. Show me: nine stops. Stop 4, Reply, rings the plan's Going, Maybe and Can't (on Up next, or the first Coming up plan waiting on you), with the tip above. Stops 7 and 8 are on the Crew tab: the crew chat card under the group card, then the Circles section.
4. Use Android's back gesture mid tour: it ends where it is, with no tour coming back.

**3. Joining by code (Done when 2).** Sign out on one phone (this forgets the tour for that person), sign up a third new person, and join the group with its code. The offer rises over the toast, as in step 1.

**4. Every way to say no (Done when 1, 10).** Each needs the offer due again: sign out and in as a new person, or delete and reinstall Rounds, then start or join a first group. Close the offer one way each time: Not now; the X; a tap on the blur above or below the window; a swipe down on the window; Android's back gesture. Each ends it with no tour, and it never comes back by itself.

**5. Mid tour (Done when 10).**

1. Taps on the dim and on the ringed control do nothing. The tour never makes you use the control.
2. Skip on any stop but the last ends it where it is.
3. Start the tour from Settings (step 9) and quit the app mid tour. Open it again: no tour, no offer.

**6. Closed before the offer showed (Done when 4).**

1. As a new person, start a first group and quit Rounds while "You're in" is still showing.
2. Open Rounds from its icon: the launch lifts onto a blurred Home with the offer already in place, nothing rising.
3. With the offer due again (a new person), quit within a second of Home showing, before the offer rises, then open Rounds by tapping a push from another phone (a chat message in a plan you're in): no offer. Go back to Home: none. Send the app to the background and bring it back: none. Quit, open from the icon: the offer is there.

**7. Nobody else gets it by itself (Done when 3).**

1. Sign in on a fresh install as someone already in a group: no offer, ever.
2. Install this build over a phone on 1.5 that is already in a group: no offer. (If What's new is due on that build, the deck shows instead, as it does today.)
3. Join a second group later, as the person from step 1: no offer.
4. Sign out and back in as the person from step 1: no offer.
5. A guest who answers a one-off and never joins a group: no offer, and no Take the tour row in Settings while inside the one-off.

**8. Never over another screen, and before What's new (Done when 5, 6).**

1. Start a first group and open a sheet (New event) quickly, within a second and a half of Home showing. Leave it open: no offer over it. Close the sheet; the offer waits for the next plain open from the icon.
2. Both due at once: on a phone that has opened 1.5 signed in as someone with no group, install a build carrying version 1.6.0 (`--build-name 1.6.0`), then start a first group. The tour's offer shows first; What's new shows at the next plain open from the icon.

**9. Take the tour in Settings (Done when 14).**

1. Settings: Take the tour sits right under What's new, with a compass, "Take the tour" and "A quick look around Rounds." Light and dark.
2. Open Settings from Home and tap it: Settings closes back to Home with its usual back move, then the dim and the first stop fade in. No offer first. It plays for the selected group, whatever the memory says.
3. Open Settings from the Crew tab and tap it: Settings closes to the Crew tab, and the tour switches to Home for its first stop.
4. Inside a one-off, the row isn't there.

**10. Largest text on a small phone (Done when 11).** On the smallest phone you have (an iPhone SE or mini, or a small Android), set the text size to the largest the phone allows, then play the tour from Settings as someone in a group with others in it.

1. Stop 3, New event: the tip takes all the room below the control, Next sits over Skip at full width at its foot, and the words scroll inside it (`V2TourLarge`).
2. Walk every stop to Done. Nothing is cut off and every word can be read by scrolling the tip.
3. Known, from before the tour: on the Crew tab at this size the Owner chip in a member row runs past its room when a friend owns the group, and the crew chat card is taller than the room under the Crew title, so its ring can't be whole on screen. Note what you see at stops 7 and 8.
4. On a large phone at the same size the tips hold as drawn.

**11. Reduce Motion (Done when 12).** Turn Reduce Motion on (iPhone: Accessibility, Motion; Android: Remove animations).

1. The offer fades in, with no rise; Not now fades it out.
2. Show me: each stop crossfades in place, with no glide, no ring pop and no rise. A tab change is the fast crossfade.
3. Text never changes size in any of it, with Reduce Motion on or off.

**12. Screen readers (Done when 13).** VoiceOver on the iPhone, TalkBack on Android.

1. The offer is read as a dialog named "Take the tour", the drawing as one image, then the heading, the line, Show me and Not now.
2. Show me: each stop is announced as "Tip 1 of 6" (or of 9), then its title and line. Flutter can't move a screen reader's focus by hand, so the tour announces each stop as it lands (Part B, B4). Write down where focus actually sits on each phone.
3. Nothing under the dim can be reached while the tour runs. Android's back gesture ends it with TalkBack on.

**13. Before a release.** Release prep runs the tour's pick again and replaces `docs/tour-pick.md` (`docs/RELEASES.md`). If the tour ships in 1.6.0 and you want people already on Rounds told, "Take the tour, in Settings" can replace one of the Also new lines (plan's Decided 16).
