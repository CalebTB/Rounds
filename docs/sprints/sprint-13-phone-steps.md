### Steps on real phones

**iPhone only. Android is on hold (decision 13)**: the site and the app serve only Apple's links, and Sign in with Apple is iPhone only. Nothing below is run on Android this sprint. A second iPhone (or an iPad) is needed to scan the QR; any phone's camera can be the scanner.

Sprint 13 adds one migration, `20261204215400_finish_getting_in.sql` (`invite_preview` for anyone signed out, and its limits), plus the invite link, the QR, Sign in with Apple and the email link. The app's screens and flows are proved on fakes by `test/done_when/sprint13_done_when_test.dart`, and the server's side (a live code previews to someone signed out, a replaced one reads expired, an unknown one reads unknown, a person with no group joins with it) by `test/local_stack/invite_link_local_stack_test.dart`. The steps below prove what only phones can: Messages, the web page, Apple's sheet, a camera, and the launch motions.

**Before you start (all Caleb's)**

1. The pull request for `sprint-13/getting-in` is merged and the site is deployed to `roundsapp.net`. Open `https://roundsapp.net/join/ABCDEF` in a browser and expect the page with the code and the iPhone button.
2. Push the migration: `supabase db push --remote --dry-run`, read it, then `supabase db push --remote`.
3. `.env.live.json` has `WEB_BASE=https://roundsapp.net`. Without it the app writes `rounds://join/<CODE>` links, which Messages does not make tappable.
4. Install the build from `main` (or the branch) on the iPhone, pointed at live, in **profile** mode: `flutter run --profile --dart-define-from-file=.env.live.json`.
5. Phone 1 is signed in as Sam, owner of The Usuals. Have a second iPhone, signed out, and (for step 1) one iPhone that has never had the app, or delete it first.
6. A real Apple ID for step 5, and an email address you can open on the phone.

**1. A link tapped in Messages opens Join for that group on a phone with the app, and the web page on a phone without it.**
1. As Sam, open Crew, Invite to group. Tap Share and pick Messages. Expect the message with the link and the code typed in. Send it to the second iPhone's number. (Text it was taken out in Sprint 17, decision 19.)
2. On the second iPhone (app installed, signed out), tap the link in Messages. Expect the app to open on "Sam invited you to The Usuals" with Join, not the web page and not Welcome.
3. On an iPhone without the app, tap the same link. Expect the web page with the code and the iPhone button, and nothing broken.
4. Tap Share on Invite to group and send the link to Notes. Expect the link and the code in the message, and the link to be tappable.

**2. An expired or replaced link says so.**
1. As Sam, tap Make a new link on Invite to group and confirm. Expect a new QR and code together.
2. On the second iPhone, tap the old link in Messages. Expect "This invite has expired", Sam's name in the line, and no Join.
3. Tap the new link. Expect Join for The Usuals.

**3. Someone already in the group goes straight in.**
1. On Sam's own phone, tap the link in Messages. Expect "You're already in The Usuals" and Open The Usuals. Tap it: expect Home.
2. Expect Crew to show Sam once, and the member count not to change.

**4. The link in the email signs in on the same phone, and the code still works.**
1. On a signed-out iPhone, tap Continue with email, enter an address, tap Send link. Expect Check your email.
2. Open the email on the same phone, in Gmail, and tap Sign in to Rounds. Expect the app to open and Check your email to move on by itself, with no code typed (decision 28). If Gmail opens the link in its browser instead, expect "Sign in to Rounds" with an Open Rounds button; tap it and expect the same.
3. Sign out. Send again, this time type the 6-digit code from the same email. Expect it to sign in as before.
4. Tap the button in an email whose code or link was already used. Expect Check your email's "That code has expired", or on Welcome a toast saying the link has expired or was used.
5. Repeat 2 from an invite (steps 1 and 2 above, then Join, Continue with email). Expect Your profile with no step dots and no Pay links, then the joining place, then Home in The Usuals.

**5. Sign in with Apple makes an account, and signing in again returns to the same one.**
1. On a signed-out iPhone, tap Sign in with Apple on Welcome, using a real Apple ID. Expect Apple's own sheet, then Your profile.
2. Finish your profile and start or join a group. Sign out in Settings.
3. Tap Continue with Apple again, with the same Apple ID. Expect the same person and group, and not Your profile again.
4. Close Apple's sheet part-way. Expect Welcome, with nothing said.
5. Try Log in, then Sign in with Apple, too. Expect it to land in the same place.

**6. The QR scanned with another phone's camera opens the same place as the link.**
1. As Sam, open Invite to group. On the second iPhone open the Camera and point it at the QR. Expect a banner for the link, and tapping it to open the app on Join (the web page if the app is not installed).
2. Compare with the link from step 1: expect the same group.
3. Do the same from the smallest iPhone you have as Sam's phone, held at arm's length and on a dim screen. Expect the QR to scan at that size on the first try.
4. Set the largest text size. Expect the QR still to scan, and the page not to cut it off.

**A. Copy invite link in an event's More menu**
1. As Sam, open an event, tap More, Copy invite link. Expect a confirmation toast, and Paste in Notes to give the same link as Invite to group.
2. As Jordan (a member, not the host), the same.

**B. Motions and text size**
1. Motion 1: delete the app, install it fresh, open it. Expect the first-open motion once.
2. Motion 2: force-quit and open it again. Expect the cold-start motion, and not Motion 1.
3. Leave the app and come back from the app switcher. Expect neither motion.
4. Turn on Reduce Motion in Settings, Accessibility, Motion, and repeat 1 to 3. Expect the fast crossfade each time and no movement.
5. At the largest text size, look at Welcome, the invite (live, expired, already in) and Your profile from an invite. Expect nothing cut off and every button reachable by scrolling.
