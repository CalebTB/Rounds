### Steps on real phones · What's new piece 1

What's new piece 1 ("The preview after an update") shows a deck of cards once after every store update, over a blurred Home, and adds a What's new row to Settings that opens it again. The tests prove the rule, the gate, the deck and the cards, and the board goldens guard the look. Caleb walked the update from 1.5 on a simulator on Dec 16. These steps cover what only real phones show: the update from the store build, the system's own screen readers, the largest text on a small phone, Reduce Motion and Android's back gesture.

Nothing in this piece is on the server, so any build of `dev` works, against staging or the local stack. A build for these steps must carry version 1.6.0 (`--build-name 1.6.0`, or the 1.6.0 release candidate), since the cards are for 1.6.0 and `pubspec.yaml` on `dev` still says 1.5.1. With 1.5.1 installed the app has no cards for its version, so nothing shows and the Settings row is hidden.

**Before you start**

1. A real iPhone with Rounds 1.5.0 from the App Store or TestFlight, and a real Android phone with 1.5.1 from the Play closed test, each signed in to a group with at least one event, so Home has something on it.
2. Open Rounds once on each, so the phone has opened 1.5 before.
3. A 1.6.0 build of `dev` for each phone, ready to install over the store build (TestFlight or Xcode for the iPhone, the Play internal track or `flutter install` for Android).

**1. The update from 1.5 (Done when 1).** On each phone:

1. Install the 1.6.0 build over 1.5 and open Rounds from its icon.
2. The launch opens straight onto Home blurred, with the deck already in place on its first card, React and reply. Nothing rises and there is no pause (Caleb's change of Dec 16; the plan's Done when 1 still says "a beat after Home has arrived").
3. The heading reads "WHAT'S NEW IN 1.6" in coral over "What's new", with the X. Five dots, Next.
4. Close it with the X. Quit Rounds and open it again from the icon: no deck. Once more: no deck.

**2. Moving through the deck and closing it (Done when 7, 8).** From Settings, What's new (step 6 opens it):

1. Tap Next to the end: Crew chat, Plans from a message, Nudge who hasn't answered, then Also new with its five lines. The dots move; Next turns to Done on Also new. The neighbours peek in at the sides and every window is the same height.
2. Swipe right to go back a card, swipe left to go on.
3. Close it each way, opening it again from Settings between them: the X; a tap on the blur above or below the deck; a swipe down on a window; Done on the last card; on Android, the back gesture.
4. Light and dark (switch the phone's appearance): the heading reads clearly on the blur in both.

**3. A fresh install (Done when 2).**

1. Delete Rounds, install the 1.6.0 build and sign in. Welcome's intro plays as before and Home opens with no deck.
2. Quit and open again: still no deck. Settings still has the What's new row.

**4. A push or a link opens the app (Done when 4).** This needs the deck to be due again, so on one phone repeat "Before you start" and step 1.1 (put 1.5 back, open it once, install 1.6.0 over it), but don't open Rounds from its icon yet.

1. From another phone, send something that pushes this one (a chat message in an event it's in). Open Rounds by tapping the push: the event's page opens and no deck shows. Go back to Home: still none.
2. Send the app to the background and bring it back: none.
3. Quit Rounds and open it from its icon: the deck is in place over Home.

**5. Never over another screen (Done when 5).** With the deck due (as in step 4), open Rounds from its icon with the phone in airplane mode: if No connection shows, no deck shows over it. Turn the network back on, quit, and open from the icon: the deck shows. (The deck also never shows over sign-in, setup, Allow notifications or Update required; the tests cover those, since they're hard to reach on a signed-in phone.)

**6. The Settings row (Done when 12).**

1. Settings: What's new is the first row of the group with Help and contact, with a sparkle, "What's new" and "See what came in Rounds 1.6."
2. Tap it: the deck rises over Settings from its first card (from Settings it still rises, as Motion 46 draws).

**7. Screen readers (Done when 11; Parts B9 and the close's review).**

1. VoiceOver on the iPhone, TalkBack on Android. Open the deck from the Settings row.
2. Focus lands on the heading "What's new" first. The deck is read as a dialog named "What's new". Each window reads "Card 1 of 5", then the picture's own label, the title, the line and the where line. The peeking neighbours aren't read.
3. Move to Next and activate it: the next card is read as "Card 2 of 5".
4. Close it with the X: focus goes back to the What's new row in Settings. Part B sends focus there itself for TalkBack and relies on VoiceOver to put it back; check both.
5. Nothing in the app moves focus to the heading by hand; it relies on each phone's own dialog handling (the review's note). If either phone starts somewhere else, write down where.

**8. Largest text on a small phone (Done when 9).** On the smallest phone you have (an iPhone SE or mini, or a small Android), set the text size to the largest the phone allows (on the iPhone, Accessibility, Larger Text, all the way up).

1. Open the deck from Settings. The neighbours step out of view, the window fills the space between the heading and Next, and the card scrolls inside it. The picture keeps its drawn size; the words grow.
2. On the smallest phones the heading, the window and the button may scroll together instead (Part B's B3). Either way, read every card to its end, reach Done and close it. Nothing is cut off.
3. On a large phone at the same size, it holds as drawn.

**9. Reduce Motion (Done when 10).** Turn Reduce Motion on (iPhone: Accessibility, Motion; Android: Remove animations).

1. Open the deck from Settings: the blur and the deck fade in, with no rise.
2. Next and the swipes change the card in place with a crossfade, with no slide or grow. Closing fades out.
3. Text never changes size in any of it, with Reduce Motion on or off.

**10. Before 1.6.0 is sent to App Review.** On the TestFlight build of the release, open What's new from Settings and check every card's title, line and where line against the "Preview cards" in 1.6.0's notes in `docs/releases/` (`docs/RELEASES.md`).
