### Steps on real phones

Sprint 14 adds no migration. The dark theme is generated from the same tokens, follows the phone, and leaves the launch cover, Welcome and the QR tile light. The widget tests prove what a fake phone can: `test/done_when/sprint14_done_when_test.dart` (the switch in one frame with the bars and keyboard following, the QR's colours, Welcome and the cover on light plum, Apple's black and white button, no widget asking whether the theme is dark) and `test/theme/token_contrast_test.dart` (contrast). `scripts/check_dart.py` rejects a dark check on every write, and `scripts/selftest.py` proves it does ("a dark check"). The steps below prove what only phones can: the real status bar, the Android navigation bar, the keyboard, a camera, and how it looks.

**Before you start**

1. Install the build from the branch on an iPhone and an Android phone, in **profile** mode, signed in as Sam, owner of The Usuals, with a few events, a poll, a chat, a cost, a bring list and a Secret Santa so every screen has something on it.
2. Set each phone to Dark (iPhone: Settings, Display and Brightness. Android: Settings, Display, Dark theme). Note that Android's dark theme setting is the one Rounds follows.

**1. Every screen in the design index, walked in dark, on an iPhone and on an Android phone.**
For each set, open every screen below and expect: text readable, no light patch left over from the light theme (cards, sheets, fields, chips, toasts, skeletons), nothing cut off, the status bar clock and icons light. Tick it on each phone.
- Sprint 0, motions: Tabs and bell, Screen transitions and sheets, the control and feedback motions.
- Sprint 1, Crew and invites: Crew tab, Just you, Invite to group, Join or start a group (and Code didn't work, Starting one), Home new group and Friends in, Your profile.
- Sprint 2, Events and RSVP: Create event (and Empty, Where), Edit event, Event detail (and Host menu), Events tab (and Nothing planned), Home (and Couldn't load, Loading, Offline). RSVP pick and Card to event page.
- Sprint 3, Secret Santa: Are you in, Draw confirmation, Event with Secret Santa, Host setup, You're in (and Adding a link), Your match hidden and revealed, Add a pair. The reveal and Drawing names motions.
- Sprint 4, Sign-in: Email (and Invalid email, Too many tries), Log in, Check your email (and Expired, Wrong code), Signed out unexpectedly, Welcome (stays plum, see 4).
- Sprint 5, Events finished: Repeats (and Custom), Cancel confirmation, Event cancelled, Past event, Events tab Past, Guest list.
- Sprint 6, Pushes and the bell: Notifications (and Nothing yet), Allow notifications.
- Sprint 7, Find a date: New event set a date or poll, Vote, Everyone's answers (and 5 days), Host picks, Start a poll, Empty, Confirm the day, Date set.
- Sprint 8, Crew and birthdays: Invite to group New link, Manage group as owner and as member (and Leave, Photo added, Remove a member, Transfer ownership), Member profile (and Block confirmation, Blocked, More menu, No pay links), the birthdays on Crew and Home.
- Sprint 9, Event chat: Event chat, After the event, No messages yet, Message not sent, Muted, Offline, Delete and Report confirmations, Reported, and the phone's own menu on a friend's message and on yours.
- Sprint 10, Money: Add expense (and Empty, Pick the event, Your pay links), Expense (and You paid), Owed to you (and Nudged), Pay links, Settle up (and Marked paid, Zelle copied).
- Sprint 11, You: Calendar feed (and New link), Settings (and Delete account, Scrolled to the end, Pushes off on the phone, Sign out), Your profile and Edit.
- Sprint 12, Bring list: Bring list, Nothing yet, Host, You claimed one.
- Sprint 13, Getting in: Invite link (and Check your email, Email, Expired, Already a member, Your profile, Make your account).
- The Dark set in the index: compare each screen above with its dark board.

**2. Switching the phone between light and dark while Rounds is open changes it at once, with nothing left behind.**
1. With Rounds open on Home, pull down Control Centre (iPhone) or the quick settings (Android) and toggle dark. Expect the whole screen to change on the next frame, no fade and no half-and-half, then switch back.
2. Repeat on: Event detail, the Events tab with the keyboard up in Create event's title, an open sheet (RSVP or a menu), an open Toast, Event chat with the keyboard up, Settings.
3. With the keyboard up, switch. Expect the keyboard itself to change to its dark look (iPhone) or the field to stay usable (Android), and the typed text to stay.
4. Switch while pushing a screen and while a sheet is dragging. Expect no flash of the other look after it lands.
5. Switch while on Welcome, and on Check your email. Expect Welcome to stay plum.
6. Status bar: in dark, the clock, battery and signal are light on every tab, on Welcome and on a sheet; in light they are dark. On Android also check the navigation bar's buttons or the gesture pill in both.
7. Background the app, switch the phone to the other look, come back. Expect the new look, with no old frame shown.

**3. Contrast.** Proved by `test/theme/token_contrast_test.dart`. On a phone, spot check text muted on a card in dark in sunlight and at low brightness; expect it readable.

**4. The QR code still scans with the phone in dark.**
1. With Sam's phone in dark, open Invite to group. Expect the QR on a white tile with deep plum modules, and "Scan with a phone camera" in the dark muted text outside it.
2. With a second phone, also in dark, scan it with its Camera. Expect a banner for the link and the app to open on Join on the first try.
3. Do it at arm's length, at low brightness and at the largest text size. Expect it to scan.
4. Switch Sam's phone to light and scan again. Expect the same result.

**5. No widget asks whether the theme is dark.** Proved by the test in `sprint14_done_when_test.dart` and by `scripts/check_dart.py`. Nothing to do on a phone.

**A. Launch, Welcome and Apple**
1. Force-quit and open the app in dark (signed in, and signed out on a later open). Expect the launch cover on plum, the mark and wordmark as in light, then a clean hand-over to Home in dark with no flash of white.
2. Delete and install fresh in dark. Expect Motion 1 on plum, and Welcome on plum with a white Apple button.
3. On Log in, and on the invite's Make your account sheet, in dark: expect Apple's white button. In light: the black one.

**B. Reduce Motion and text size**
1. Turn on Reduce Motion, then switch light and dark with the app open. Expect the same instant change, and the fast crossfade on screen changes.
2. At the largest text size, in dark, look at Home, Event detail, Event chat, Settings and Invite to group. Expect nothing cut off and every button reachable by scrolling.

### The launch (Motions 1, 25 and 26)

Build from `sprint-14/launch-motions` in **profile** mode (debug starts slowly and makes the spin run long).

1. **Fresh install.** Delete Rounds, install, open. Expect plain plum, then two small circles pop in apart and spin one turn, grow and join on a last turn, the lens pops, and Welcome builds as before (the name rises, the logo lifts, the buttons rise).
2. **Cold start signed in.** Swipe Rounds away in the app switcher, open it. Expect plain plum, the circles spinning until Home is ready (at least one full turn), then they join, the logo fades as a circle opens from its middle onto Home, the tab bar slides up and Home's cards rise in one by one. Nothing flies to the top bar.
3. **Slow data.** Turn on a slow network (iPhone: Settings, Developer, Network Link Conditioner, "Very Bad Network"), cold start. Expect the spin to keep turning until Home loads, and never more than about ten seconds.
4. **Opened from a push.** With Rounds closed, tap a push. Expect the spin, then the circle opens onto that push's screen.
5. **The app switcher card.** With Rounds open, go to the home screen, then open the app switcher. Expect Rounds as a plum card with the logo, not the screen.
6. **Back after two minutes.** Leave Rounds for two minutes, come back. Expect the plum card's logo to hold a beat, then a circle opens onto exactly the screen you left, same scroll position, nothing rising in.
7. **Back after ten seconds.** Leave for ten seconds, come back. Expect the plum to fade away fast, no opening.
8. **A push after a minute away.** Leave for over a minute, tap a push. Expect its screen straight away, no load-in.
9. **Things that must not bring up the plum.** Pull down Control Center and close it; get a permission prompt (Turn on notifications in Settings when the phone hasn't been asked); open the share sheet from Invite to group. Expect no plum each time.
10. **Reduce Motion** (Settings, Accessibility, Motion). Repeat 1, 2 and 6. Expect a still logo and a fast crossfade each time.
11. **Dark.** With the phone in dark, repeat 2 and 6. Expect the same plum (the light one) and the circle opening onto the dark screen.
