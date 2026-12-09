# Rounds sprint plan

> Mirror of the claude.ai doc "Rounds Sprint Plan" (revision 205, copied Dec 8, 2026).
> The doc is the source. Don't edit this file by hand: when the doc changes, replace this file with a fresh copy.

Nov 27, 2026 · Caleb

## The target

Secret Santa names are drawn on Dec 18, 2026, 21 days from today. The work is five sprints and three fix days. Sign-in is built last, so friends have the app three days before the draw.

_[Drawing in the source doc: December build · 5 sprints, 3 fix days, 1 draw]_

Every feature is built and tested on seven test people first. Real sign-in comes last, so friends get the app on Dec 15 and have three days to join, answer and write a wish list.

The plan assumes work on all 21 days, weekends included. The Risks section says what gets cut first if a sprint runs over.

## The December build

The December build is the shortest path to a real draw: sign in, join the group, one event, Secret Santa. Everything else in the MVP is designed and waits for its own sprint after December 18.

Sign-in is the last thing built. Until Sprint 4 the app opens on a "Sign in as" list of seven test people, which friends never see.

| Area | In the December build | Waits until after |
| --- | --- | --- |
| Sign-in | Continue with email, then the 6-digit code typed in | Sign in with Apple, the link in the email, the launch animation |
| Profile | First name and birthday | Photo, pay links |
| Group | Start a group, or join with a typed code. Crew list. Invite sheet with the code, Copy and Share | Invite link and QR, web invite page, member profiles, group settings, the birthdays strip |
| Home | The new-group steps and the next event | Coming up, the birthday row, balances, the bell |
| Events | Create (name, day, time, where, note, Secret Santa switch), upcoming list, event page with RSVP, edit | Repeats, guest list, plus-ones, cancel, past events, directions |
| Secret Santa | All of it: I'm in or Not this year, wish list, gift limit, pairs who can't draw each other, the draw, tap to reveal | Nothing |
| Notifications | None. Screens refresh when opened or pulled down | Pushes, reminders, nudges, the bell's list |
| Theme | Light | Dark |

Find a date, event chat, the bring list, money, settings and the calendar feed are not in the December build at all. The tab bar shows Home, Events and Crew; Money appears with its own sprint, so nobody taps a dead tab.

Done for December means one walk-through works on a friend's own phone: install from a link, sign in with an emailed code, type the group code, answer "I'm in", write a wish list, and after the draw tap to see the match.

## Errands

Building starts today with no account to wait on. Two errands still start today, because their wait is calendar time, and two move to the days before sign-in.

- [ ] Today: enrol in the Apple Developer Program as an individual ($99 a year).

    This is about getting the app onto iPhones, not about sign-in, and it is the one wait that can't be bought back. Apple's order email promises processing within 2 business days, but [one individual who enrolled on Nov 7, 2026](https://developer.apple.com/forums/thread/858592) was still waiting 12 days later. Nothing needs the account until Sprint 4.
- [ ] Today: create the Supabase project.

    Sprint 0 needs it for the test people. No domain or email sender yet.
- [ ] By Dec 4: ask every friend what phone they have.

    If nobody is on Android, skip Google Play for December. If someone is, open a Google Play Console account ($25 once) and collect their Google account emails. Internal testing has no entry requirement and takes up to 100 testers from an email list; builds arrive within minutes, though the first test link can take several hours to appear ([Play Console help](https://support.google.com/googleplay/android-developer/answer/9845334)).
- [ ] By Dec 8: buy the domain (about $12 a year) and set up an email sender on it.

    Supabase's built-in sender only delivers to your own project team and stops at 2 emails an hour, so friends can't get sign-in codes without custom SMTP. With it, the limit starts at 30 an hour and can be raised ([Supabase docs](https://supabase.com/docs/guides/auth/auth-smtp)). Add the SPF, DKIM and DMARC records the provider gives you, and leave a few days before Sprint 4 for them to spread.

Google's rule of 12 testers opted in for 14 days only gates a public release ([Play Console help](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)). It doesn't touch December and comes back in the last sprint of the MVP.

## Sprints to December 18

Five sprints, one feature each, with the feature's screens built in the same sprint. Each one lists what it builds, its tables, its motions, what it leaves out, and the checks that make it done.

| Sprint | Ends with | Status |
| --- | --- | --- |
| Sprint 0 · Foundations | An empty Rounds with its theme, three tabs and seven test people to sign in as | Done |
| Sprint 1 · Crew and invites | Two test people on two phones in one group, joined by a code | Done |
| Sprint 2 · Events and RSVP | The swap is an event and every test person can answer | Done |
| Sprint 3 · Secret Santa | A full draw and reveal among the test people | Done |
| Sprint 4 · Sign-in for real | Real accounts by emailed code, and the build on friends' phones | Done |
| Fix days | Friends join and sign up, and a full test draw passes | Not started |

A sprint's status changes to Done only when you say its checks pass.

### Sprint 0 · Foundations · Nov 27 to Nov 29

No feature yet. This is the ground every screen stands on, built once so no screen invents its own values.

**Builds**

- The Flutter project for iPhone and Android, with Riverpod, go_router and freezed as the spec sets out.
- The design hand-off, in the repo: `tokens.json`, every Final screen and motion board as a file, and the build notes, with `CLAUDE.md` pointing at them. Claude Code builds from these files, not from a chat.
- The theme, generated from the design system's `tokens.json`: colors, text styles, spacing, radii, shadows, and the motion curves and durations. Light only for now.
- The shared components the December screens use: buttons with their loading state, text field, top bar, tab bar, card and list group, avatar, chip, switch, sheet, toast, and the loading, empty, error and offline states.
- The app shell: a tab bar with Home, Events and Crew, defined in one list so Money is one line later.
- A stand-in for sign-in: seven test people, each a real Supabase account, picked from a "Sign in as" list that only exists in development builds. The app reaches sign-in through one interface, so Sprint 4 swaps the real thing in without touching a feature.
- The Supabase wiring: migrations in the repo, applied by the Supabase CLI, and a local stack to build against.
- CI on every pull request: `flutter analyze`, `flutter test` and a migration check.
- Two guard checks in CI for your rules: no color, size or duration written outside the theme, and no file over a set length. I suggest 400 lines.

**Tables:** `app_config`.

**Motions:** Motion 3 (curves, timing and the loader) as theme values. Motion 9 (tabs) and Motion 10 (push). Motions 11 and 12 (the control and feedback kits) for the components built here. Reduce Motion swaps each one for the fast crossfade.

**Done when**

- The empty app opens on a real iPhone and a real Android phone, and the three tabs switch.
- Picking a test person opens the app as them, and signing out returns to the list.
- A new Claude Code chat can find the board file and the build notes for any December screen from the repo alone.
- Changing one color in `tokens.json` changes it everywhere after a rebuild.
- CI is green, and each guard check fails when you break its rule on purpose.
- Nothing is clipped on the smallest and the largest phone size.

### Sprint 1 · Crew and invites · Nov 30 to Dec 2

**Screens:** Your profile, Join or start a group, Crew tab, Invite to group, Home for a new group.

**Builds**

- Your profile: first name and birthday month and day required, year optional. A test person with no profile lands here first.
- Join or start a group: type an invite code, or name a new group. Joining by code runs on the server, so a code can be checked without opening the invites table to anyone.
- Crew tab: the group card with Invite, then every member with their birthday, you first. The just-you state.
- Invite to group: the code is made on the server, with Copy, and Share opening the phone's share sheet. A code lasts 7 days; opening the sheet after that makes a fresh one.
- Home for a new group: the two steps, Invite friends then Start an event. Step 1 ticks when the first friend joins.
- Pull down to refresh on Home and Crew.

**Tables:** `profiles`, `groups`, `memberships`, `group_invites`. Row-level security on all four, anchored on `memberships`.

**Motions:** Motion 23 (first arrival on Home), plus the sheet and toast from the kits.

**Not yet:** photo, pay links, the invite link, QR and Text it, Make a new link, member profiles, group settings, the next-birthdays strip.

**Done when**

- One test person starts a group. A second, on another phone, joins with the typed code and shows in the first one's Crew list after a pull down.
- A brand-new test person is walked through Your profile, then Join or start a group, and lands on Home.
- An expired or mistyped code says so plainly.
- Tests prove a test person outside the group can read nothing from the four tables.
- Share opens the share sheet with the code in the message.

### Sprint 2 · Events and RSVP · Dec 3 to Dec 5

**Screens:** Create event, Events tab, Event detail, Edit event, and the Up next card on Home.

**Builds**

- Create event as one form: name, day, time, where, note, and the Secret Santa switch. It needs a name and a day to send, and it goes to everyone in the group. Day and time open the phone's own pickers.
- Events tab with the upcoming events.
- Event detail: the single-scroll page with Who's coming and the RSVP under it. Nothing is picked until you answer, and answering saves at once.
- Edit, in the host's More menu: the create form prefilled.
- Home: the soonest event as Up next. The new-group steps leave once the first event exists.
- Times are stored as exact moments, and each phone shows them in its own time zone.

**Tables:** `events`, `rsvps`.

**Motions:** Motion 5 (RSVP) and Motion 14 (card to event page, built on the Flutter team's [animations](https://pub.dev/packages/animations) package).

**Not yet:** Repeats, the Bring list switch, guest list, plus-ones, cancel, past events, directions, counts that update live, and the RSVP inside the Home card.

**Done when**

- One test person creates the swap as an event with Secret Santa on, and every other test person sees it after a pull down.
- A phone set to Eastern shows 9 PM for an event made at 8 PM Central.
- An RSVP saves at once, survives a restart, and can be changed.
- Only the person who made the event sees Edit.
- A test person outside the group can't read the event or its replies.

### Sprint 3 · Secret Santa · Dec 6 to Dec 11

The whole feature, built and tested on the seven test people before any friend has the app.

**Screens:** the Secret Santa card on the event page, and the Secret Santa screen in its four states: before you answer, signed up, host setup, and drawn.

**Builds**

- The card on the event page, opening the Secret Santa screen.
- "I'm in" or "Not this year", separate from the RSVP and changeable until the draw. Who's in so far.
- The wish list: one note plus link tiles. Add a link takes the link and an optional name. A link pasted into the note moves into a tile, and nothing is fetched from the site.
- Host setup: the gift limit, and the pairs who can't draw each other, picked with person tiles.
- Draw names: asks first, needs at least 3 people, and locks who's in.
- The draw itself, one function on the server. It writes every pair or none.
- If the pairs make a draw impossible, the host is told to remove one.
- Your match: hidden until you tap it, and hidden again when you leave the screen. Your match's wish list sits under it.

**Tables:** `secret_santa`, `ss_participants`, `ss_exclusions`, `ss_assignments`, `ss_wishes`.

**The rule that can't bend:** each phone is only ever sent its own match. Nobody else can read a pair, the host included, and the database enforces that, not the app.

**Motions:** Motion 24 (drawing names), Motion 8 (the reveal) and Motion 19 (tile pick, for the person tiles).

**Not yet:** the push that says names are drawn. In December you tell the group yourself, and each friend sees their match card rise when they open the event.

**Done when**

- With the seven test people and two blocked pairs, 200 test draws each give everyone exactly one match, never themselves and never a blocked pair.
- Signed in as each test person in turn, the host included, a read of the pairs returns that person's own row and nothing else.
- A wish list reads for its owner before the draw, and for its owner and their Santa after it. Nobody else.
- A second draw, a late "I'm in" and a draw by someone who isn't the host are each refused by the server.
- An impossible set of pairs gives the host the message and writes nothing.
- The match hides again every time you leave the screen.

### Sprint 4 · Sign-in for real · Dec 12 to Dec 14

The last thing built. Every feature already works, so this sprint swaps the stand-in for real accounts and gets the app onto friends' phones.

**Screens:** Welcome, Sign in, Check your email.

**Builds**

- Welcome with Continue with email and Log in.
- Sign in: email entry, with the invalid-email and too-many-tries states.
- Check your email: the 6-digit code, moving on by itself at the sixth digit, with waiting, wrong code, expired and resend.
- Real sign-in behind the same interface the stand-in used, so no feature changes.
- Codes sent from your own sender and domain.
- The "Sign in as" list left out of the build friends get, and the test people removed from the live project.
- A way in for Apple's reviewer that needs no inbox.
- The first builds: TestFlight for iPhone, and Play's internal track if anyone is on Android.

**Tables:** none new.

**Motions:** Motion 4 (code entry).

**Not yet:** Sign in with Apple, the link in the email, Opened an invite link, Allow notifications, the web invite page, and Motions 1 and 2 (launch and return).

**Done when**

- Two phones with two addresses outside your Supabase team each get a code within a minute and sign in.
- A wrong code, an expired code and a too-soon resend each show their own state.
- Closing and reopening the app keeps you signed in.
- Every earlier test on who can read what still passes with real accounts.
- The friends' build has no "Sign in as" list, and the live project has no test people.

**While it's being built:** the code screen runs against the local stack, where sign-in emails land in a test inbox and the code can be read there with no sender at all ([Supabase docs](https://supabase.com/docs/guides/auth/testing-auth-flows)).

**Ends with:** the build goes to friends on Tue, Dec 15, with a short message giving the three steps: install, sign in, type the group code. Apple reviews the first build added to an outside tester group ([App Store Connect help](https://developer.apple.com/help/app-store-connect/test-a-beta-version/overview-of-testflight/)), and that review now falls in the last week. Risks has the way around it.

### Fix days · Dec 15 to Dec 17

Three days with nothing new in them. They are also the only days friends have the app before the draw.

- Tue, Dec 15: friends install, sign in and type the group code. You create the real swap as an event with Secret Santa on.
- Run the whole thing once for real on a throwaway event, with spare addresses of your own: sign-up, wish lists, draw, reveal. Remove that event from the database afterwards, since Cancel isn't built yet.
- Fix what turns up and send the last build by Thursday evening.
- Check that everyone who wants in has answered "I'm in". After the draw nobody can join.

**Fri, Dec 18:** tap Draw names, then tell the group.

## After the December build

Eleven more sprints take Rounds from the December build to the App Store and Google Play by mid-February. Planned Nov 29, after Sprints 0 to 4 were finished in code in three days: the code is not the slow part, so the pace is set by how many sprints you check a week, which is one or two.

_[Drawing in the source doc: After the December build · 11 sprints, 1 closed test, by week]_

Google's closed test runs beside Sprints 11 to 13, so its 14 days are over before the release sprint starts.

Each sprint ends with a build to friends, so every feature gets real use before the next one lands.

| Sprint | Ends with | Status |
| --- | --- | --- |
| Sprint 5 · Events and Home, finished | Repeats, plus-ones, cancel, past events, and a Home that shows what's coming | Not started |
| Sprint 6 · Pushes and the bell | A reminder lands on a locked phone, and the bell lists what you missed | Not started |
| Sprint 7 · Find a date | A poll turns into an event on the day most people can make | Not started |
| Sprint 8 · Crew and birthdays, finished | Member profiles, group settings, block and report, birthdays on Crew and Home | Not started |
| Sprint 9 · Event chat | A live thread on every event that clears itself a week after | Not started |
| Sprint 10 · Money | A cost is split, paid through Venmo, Cash App or Zelle, and marked square | Not started |
| Sprint 11 · You | Your profile, settings, calendar feed, sign out and delete account | Not started |
| Sprint 12 · Bring list | Friends claim what they're bringing | Not started |
| Sprint 13 · Getting in, finished | A friend taps an invite link and lands in the group; Sign in with Apple | Not started |
| Sprint 14 · Dark mode | Every screen right in dark, following the phone | Not started |
| Sprint 14.5 · Hardening | Limits on how often things can be done, a CAPTCHA at sign-in, and chat that loads in pages | Not started |
| Sprint 15 · Release | Rounds is public on both stores | Not started |

### Start early

Four things have waiting time, so each has a start-by date ahead of the sprint that needs it.

- [ ] By Dec 7: Apple Developer enrolment active, and a push key made.

    Sprint 6 can't send an iPhone push without it. If it isn't through by then, Sprint 7 swaps places with Sprint 6.
- [ ] By Dec 7: a Firebase project, used for pushes only.
- [ ] By Jan 4: the domain, with a privacy page, a terms page and a page for asking to delete an account.

    Google asks every app with accounts for a web link where people can request deletion ([Play Console help](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en-GB)). Settings links the first two in Sprint 11, and Sprint 13's invite links need the domain too.
- [ ] By Jan 11: Google's closed test running, with 12 testers opted in.

    It has to run 14 days before you can apply for a public release, so a Jan 11 start clears it by Jan 25. It needs 12 people with Android phones.

### Sprint 5 · Events and Home, finished · week of Nov 30

**Screens:** Create event with Repeats, Guest list, Edit event with Cancel, Event detail cancelled, Past event, Events tab with Past, and Home in full.

**Builds**

- Repeats on the create and edit form: six tiles, two per row, ending in Custom with its Days, Weeks, Months switch and stepper. Each tile's second line is worked out from the event's day.
- The next event in a repeat is made on the server after each one ends.
- "Bringing anyone?" under Going, from 0 to 5 guests.
- Guest list, in this order: No reply yet, Going, Maybe, Can't go.
- Cancel event in the host's More menu. It asks first. A cancelled event stays in the list, struck through, with a Cancelled chip.
- Add to calendar in the More menu.
- Events tab: the Upcoming and Past switch, held back in Sprint 2.
- Past event: who came, and Do it again, which opens the create form filled in from the old event.
- The address and Directions open the phone's chooser of maps apps, plus Copy address.
- Home in full: Up next, then the next events under Coming up. An event waiting on your answer shows the three choices in its card.
- Counts on Who's coming update live, without a pull down.

**Tables:** no new ones. `events` gains its repeat, end and cancel columns, and `rsvps` gains the guest count.

**Motions:** Motion 19 (tile pick, for Repeats and its Custom fold) and Motion 5 (the RSVP in the Home card, and Bringing anyone).

**Not yet:** Copy invite link (Sprint 13). Nudge on the guest list, and telling people about an edit or a cancel (Sprint 6). The birthday row (Sprint 8). Balances and a past event's costs (Sprint 10).

**Done when**

- An event set to repeat every week has its next one a week later, made after the first ends, at the same clock time across a daylight-saving change.
- Going with 2 guests counts as 3, and shows on a second phone without a pull down.
- A cancelled event reads struck through with its chip for every member, and can't be answered.
- An event that has ended moves to Past, and Do it again opens the form filled in.
- The address opens the maps chooser on an iPhone and on an Android phone.
- Answering from the Home card saves at once and turns into a chip.

### Sprint 6 · Pushes and the bell · week of Dec 7

**Needs first:** the Apple push key and the Firebase project.

**Screens:** Allow notifications, Notifications, Notifications with nothing yet.

**Builds**

- Allow notifications asks in Rounds' own words before the phone's prompt appears. It shows once at the end of setup, and once to friends who joined before this sprint.
- Each phone registers for pushes along with its time zone, so a time written in a push matches the phone it lands on.
- One server function sends every push. It writes the row for the bell's list first, so the list fills even with pushes off.
- Reminders before an event at 1 week, 1 day and 2 hours. All three are on until Settings arrives.
- Pushes for a new event, a changed or cancelled event, and an RSVP nudge.
- Nudge on the guest list, host only, and on Secret Santa's host setup. The same person gets one a day at most for the same event.
- The push that says names are drawn.
- The bell on Home with its red dot. Notifications is split into New and Earlier, and opening it clears the dot. Rows that need you carry a button.
- Tapping a push opens what it is about.

**Tables:** `device_tokens`, `notifications`, `notification_prefs`, `reminders`, `nudges`.

**Motions:** Motion 9 (the bell).

**Not yet:** the switches and reminder times in Settings (Sprint 11). Pushes for polls, chat, money and the bring list come with their own sprints.

**Done when**

- A reminder lands on a locked iPhone and a locked Android phone, and tapping it opens the event.
- A phone set to Eastern gets the reminder for an 8 PM Central event reading 9 PM.
- A second nudge to the same person inside 24 hours is refused by the server.
- With pushes turned off on the phone, the bell's list still fills.
- Someone who has left the group gets nothing.
- Changing an event's time moves its reminders.

### Sprint 7 · Find a date · week of Dec 14

The only sprint in the week friends join and names are drawn.

**Screens:** New event (Set a date or Poll the group), Start a poll, Vote, Everyone's answers, Host picks, Confirm the day, Date set.

**Builds**

- The plus button opens a sheet with two choices: Set a date opens the create form, Poll the group opens the poll form.
- The poll form takes a name, 2 to 5 days, one time for every day, where and a note. Send stays off until there is a name and 2 days.
- Days to offer is a strip of date tiles. The Add tile opens the phone's date picker and leaves at 5 days. Each tile has a remove badge.
- The 5-day limit is one shared value, checked in the app and again on the server.
- Vote: one row per day with Can and Can't. Each tap saves at once and can change until the host picks.
- Everyone's answers: people down the side, days across the top, a total under it, and the best day tinted. Five days fit with no sideways scrolling.
- The host sees the days ranked, with Pick on each. Friends who haven't answered are listed with Nudge.
- Pick asks first. The poll then becomes a normal event: friends who said they can are marked Going, everyone else is asked to reply, and everyone is told the day.
- Until the pick, the event shows a "Picking a day" chip and "Day not set yet".
- Each offered day is stored as an exact moment, so a friend in another time zone votes on their own local time.
- Pushes for a new poll, a nudge to vote, and the day picked.

**Tables:** `date_poll_options`, `date_poll_votes`.

**Motions:** Motion 22 (poll becomes the event) and Motion 5 (the Can and Can't answers).

**Not yet:** the grey line in chat saying a date was picked (Sprint 9).

**Done when**

- A poll can't be sent with 1 day, and the server refuses a sixth.
- Five days and seven names fit on the smallest phone with no sideways scrolling.
- A phone set to Eastern votes on 9 PM for a poll made at 8 PM Central.
- After Pick, friends who said they can are Going, the rest are asked, and everyone gets the push.
- A vote can be changed until the pick, and not after.
- Only the host sees Pick and Nudge.

### Sprint 8 · Crew and birthdays, finished · week of Dec 21

**Screens:** Member profile with its More menu, Block confirmation and Blocked; Manage group for the owner and for a member; Remove a member; Transfer ownership; Leave confirmation; Invite to group with a new code.

**Builds**

- The Crew tab gains the next three birthdays with countdowns, and the owner's tag.
- Home gains the birthday row: a reminder with a countdown and no button.
- Member profile: the birthday with its weekday and countdown. A birth year or age is never shown to other people.
- Its More menu has Block and Report. Blocking hides that person's chat messages from you once chat exists, and they aren't told. Unblock sits in a banner on their profile.
- Reports are saved where you can read them, with a way to remove a message or a member.
- Group settings is one screen with different rows for owner and member. The owner can rename the group, set its photo, remove a member and transfer ownership. A member sees who owns the group and can leave.
- The group photo opens the phone's own action sheet and photo picker, and is centre-cropped into the rounded square.
- Remove and Leave both ask first. The person loses the group's events right away and can come back with a new invite.
- An owner has to transfer ownership before leaving. Transfer picks from person tiles, and the button names the person.
- Make a new code on Invite asks first, then the old code stops working.
- Birthday reminders as a push, for anyone who hasn't switched them off.

**Tables:** `blocks`, `reports`. Photos need storage, which is switched on here.

**Motions:** Motion 19 (the person tiles in Transfer ownership).

**Not yet:** pay links and the balance on a member's profile (Sprint 10). The invite link and QR (Sprint 13). Profile photos (Sprint 11).

**Done when**

- An owner can't leave until ownership is transferred, and is a member afterwards.
- A removed member loses the group's events at once on their own phone, and can rejoin with a new code.
- After Make a new code, the old code is refused.
- Only the person who blocked can read that block, and the blocked person can't tell.
- A group photo set on one phone shows on another, everywhere the letter tile did.
- A birth year is never sent to another phone.

### Sprint 9 · Event chat · week of Dec 28

**Screens:** Event chat and its states (no messages yet, muted, offline, message not sent, after the event); the menu on a friend's message and on your own; the Delete and Report confirmations; Reported.

**Builds**

- The Chat card on the event page opens chat as its own screen. The tab bar is hidden and the message box sits above the keyboard.
- One flat thread per event, text only. Everyone in the group can read and post, whatever their RSVP.
- Friends' messages sit on the left with avatar, name and time; yours sit on the right. Days are separated, and a "New" line marks where unread messages start.
- Small grey lines for plan changes only: the time or place changed, the event was cancelled, a date was picked from a poll.
- A notice says "Chat clears 7 days after the event", and counts down once the event is over. The server deletes the messages at 7 days, and at once when the event is cancelled.
- The bell in the top bar mutes pushes for this chat, and a "Muted" pill shows while it is on.
- Tapping a message opens the phone's own small menu: Copy, plus Report on a friend's message or Delete on your own.
- Delete asks first, then removes the message for everyone. Report asks first, then hides the message for the person who reported it. The sender isn't told.
- A blocked person's messages are hidden from whoever blocked them.
- Messages arrive live. Typed offline, a message reads "Waiting to send" and goes out when the phone is back. A failed send reads "Not sent. Tap to retry."
- A push for a new message, unless the chat is muted.

**Tables:** `event_messages`, `event_chat_state`.

**Motions:** Motion 21 (send a message).

**Not yet:** the switch for all chats in Settings (Sprint 11).

**Done when**

- A message sent on one phone shows on another within a couple of seconds, with no pull down.
- A message typed offline goes out once when the phone is back online, never twice.
- A reported message is hidden for the reporter only, and a blocked person's messages for the blocker only.
- Seven days after the event ends the messages are gone from the server. Cancelling removes them at once.
- A muted chat sends no push.
- Someone outside the group can't read or post.

### Sprint 10 · Money · week of Jan 4

**Screens:** Money tab (and with no costs yet, and all square); Add expense (and empty, pick the event, your pay links); Expense (and when you paid); Owed to you (and nudged); Settle up (and marked paid, Zelle copied); Pay links.

**Builds**

- The Money tab joins the tab bar. It is one scrolling screen: the two totals, You owe, Owed to you, then Activity.
- Add expense is a form: amount, what it was for, the event, and who is in. It needs the first three to send. Opened from an event, the event is filled in.
- Whoever adds a cost is the one who paid. It is split evenly between the members who are going. Anyone can be left out, and guests are not counted.
- Amounts are whole cents. A leftover cent stays with the payer.
- The first time someone adds a cost with no pay links saved, a sheet asks for them. It can be skipped.
- The expense screen lists who is in and who has paid. Only the payer can change or delete it, and only until someone pays their share.
- Settle up shows the amount, what it is for, the other person's pay links and Mark as paid. Venmo and Cash App open with the person and amount filled in. Zelle copies the handle.
- Either side can mark it paid. The other gets a push, and Undo is there for mistakes.
- Owed to you has Nudge, once a day at most, and Mark as paid.
- Nothing is netted across people or events, and there are no part payments.
- Home gains Balances with Pay and Nudge. A member's profile gains their pay links and the balance between you. The event page gains its Costs card, and a past event keeps its costs.
- An event with unpaid shares can't be deleted. Pay and Nudge are off while offline.

**Tables:** `expenses`, `expense_shares`.

**Motions:** Motion 6 (mark as paid, to all square) and Motion 16 (add an expense).

**Not yet:** changing your pay links from your own profile (Sprint 11).

**Done when**

- $10 split three ways adds up to exactly $10, with the extra cent on the payer.
- Pay opens Venmo and Cash App with the person and the amount, on real phones. Zelle copies.
- Either side marks it paid, the other gets the push, and Undo puts it back.
- A second nudge on the same day is refused by the server.
- Paying the last thing you owe ends on All square.
- Nobody outside the group can read a cost or a share.
- Offline, Pay and Nudge can't be tapped.

### Sprint 11 · You · week of Jan 11

**Screens:** Your profile and its Edit form; Settings (and scrolled to the end, and with pushes off on the phone); Sign out; Delete account; Calendar feed (and with a new link).

**Builds**

- Your initial on Home opens your profile: birthday, pay links, your group, and a Settings row. Your own row on the Crew tab opens it too.
- Edit profile is a form: photo, first name, birthday with an optional year, the birthday reminders switch, and pay links. The photo opens the phone's own action sheet and picker.
- Your birth year is shown to you alone, through its own server call, because nobody can read that column directly.
- Settings has four switches: event reminders, RSVP nudges, chat messages, balance reminders. All are on by default.
- Reminder times are 1 week, 1 day and 2 hours before an event, in any combination, picked as tiles.
- When pushes are off on the phone, a banner says so and Turn on opens the phone's Settings for Rounds.
- Calendar feed gives each person one private link. Add to Apple Calendar opens the phone's subscribe prompt. Add to Google Calendar opens Google's add-from-link page. A switch adds friends' birthdays. Make a new link asks first, and the old link stops working.
- Help and contact opens an email. Terms and privacy are one row, opening the pages on the domain.
- Sign out asks first and deletes nothing. This is where it first reaches the builds friends have.
- Delete account asks first. It removes the profile, pay links, RSVPs and chat messages, and the person leaves the group. What they owe or are owed stays on the books under their first name. An owner has to transfer the group first.
- A page on the domain where someone can ask for their account to be deleted without the app.

**Tables:** no new ones. `profiles` gains its photo, calendar and deleted columns, and `notification_prefs` gets its screen.

**Motions:** Motion 19 (the reminder-time tiles).

**Not yet:** nothing in this set waits.

**Done when**

- Turning one switch off stops that kind of push and no other.
- The feed link in Apple Calendar shows every event you haven't said no to, plus birthdays when that switch is on. After Make a new link, the old link returns nothing.
- Sign out goes to Welcome, and signing in again brings everything back.
- After Delete account, friends still read "You owe Sam $12", and Sam's old sign-in no longer works.
- An owner who taps Delete account is told to transfer the group first.
- Deleting can be started from inside the app, which Apple requires of any app that lets people make an account ([App Review help](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)).
- A profile photo set on one phone shows on another.

### Sprint 12 · Bring list · week of Jan 11

Small enough to share a week with Sprint 11.

**Screens:** Bring list (and with nothing yet, as the host, and with one claimed by you).

**Builds**

- The Bring list switch on the create and edit form. Switched on, it shows as a card on the event page and opens its own screen.
- Things to bring are tiles, two per row, with the open ones first.
- Anyone in the group can add something, through the Add tile at the end.
- Each friend claims one thing. To swap, tap Undo on yours, then claim another. Claims save at once.
- You can take back something you added until a friend claims it. The host can remove anything, and removing a claimed thing tells that friend with a push.
- Cancelling the event deletes the list.

**Tables:** `slots`.

**Motions:** Motion 20 (claim an item).

**Not yet:** nothing in this set waits.

**Done when**

- Two phones claim the same thing at the same moment: one gets it, and the other is told it's taken.
- A second claim by the same person on the same event is refused by the server.
- The person who added an unclaimed thing can remove it. Only the host can remove a claimed one, and that friend gets the push.
- A claim made on one phone shows on another after a pull down.

### Sprint 13 · Getting in, finished · week of Jan 18

The last feature sprint, as you asked. Typed codes carry sign-in and invites until here.

**Needs first:** the domain.

**Screens:** Invite link (and expired, already a member, make your account, email, check your email, your profile); the web invite page; Invite to group with its link and QR; Welcome with its third button.

**Builds**

- Two small files on the domain, so a link opens the app on iPhone and on Android.
- Invite to group gains the link and the QR beside the code, with Copy on the link and Text it. The QR is drawn from the link. Make a new link takes over from Make a new code.
- Opening an invite link with the app installed shows the group and Join. A new friend makes an account on the way, skips pay links, and lands in the group.
- The expired and already-a-member states.
- The web invite page, for a phone without the app: what Rounds is, and links to install. It follows the browser's light or dark setting.
- The sign-in email carries a link beside the code, and either works. The screens get the boards' link words back.
- Sign in with Apple, as Welcome's third button.
- Copy invite link in an event's More menu.
- Someone starting a group gets the pay links step in setup. A friend from an invite still skips it.
- Motion 1 on a first open and Motion 2 on a cold start.

**Tables:** no new ones.

**Motions:** Motion 1 (launch to Welcome) and Motion 2 (launch to Home). Motion 25 replaces Motion 2 in Sprint 14.

**Not yet:** Sign in with Google, unless you say otherwise. It has no board.

**Done when**

- A link tapped in Messages opens Join for that group on a phone with the app, and the web page on a phone without it.
- An expired or replaced link says so.
- Someone already in the group goes straight in.
- The link in the email signs in on the same phone, and the code still works.
- Sign in with Apple makes an account, and signing in again returns to the same one.
- The QR scanned with another phone's camera opens the same place as the link.

### Sprint 14 · Dark mode · week of Jan 25

Dark mode, plus the new launch motions approved on Dec 5. The launch is rebuilt first, so the dark walk checks it in its final form.

**Screens:** every screen, in dark.

**Builds**

- The dark theme, generated from the same tokens as the light one. The app follows the phone's setting, with no switch inside Rounds.
- Three things keep their light values in both themes: the launch and Welcome screens, the QR code tile, and photos.
- Status bar and Android navigation bar icons follow the theme. The keyboard does too.
- Each screen is walked against its dark board, set by set, and fixed where it differs.

**Builds, the launch**

- One spinning mark, shared by all three motions: two small circles circle the centre, one turn per loader duration, then a last eased turn while they grow and connect. The spin is the loader, so the breathing mark goes.
- It spins until the app is ready: never less than one full turn, never more than the 10 seconds the cover waits today. The circles connect only once the app is ready.
- Motion 1, on a first open: the spin replaces the circles sliding in. Everything after they connect stays as built.
- Motion 25, on a cold start signed in: it replaces Motion 2. After the circles connect, the overlap opens into the screen, the tab bar slides up and Home's cards rise in one by one. The flight to the top bar's mark goes. Opened from a push or a link, it opens onto that screen.
- Motion 26, on coming back after a minute or more in the background: the plum and the logo go up as the app leaves the screen, so Rounds shows as a plum logo card in the app switcher. On return the overlap opens onto the screen you left. Under a minute, or when a push or a link brought you back, the plum lifts with the fast crossfade and nothing else plays. The minute is one value in the app config.
- With Reduce Motion on, all three are the fast crossfade and the mark sits still.
- The code that only the flight used is removed through `/prune`, after your yes.

**Tables:** no new ones.

**Motions:** Motion 1 with its new opening, Motion 25 (starting up, which replaces Motion 2) and Motion 26 (quick load-in).

**Not yet:** the group selector and the five tabs that the Motion 25 and 26 boards are drawn over. They are v2. The motions land on today's Home, with its wordmark and four tabs.

**Done when**

- Every screen in the design index has been walked in dark on an iPhone and on an Android phone.
- Switching the phone between light and dark while Rounds is open changes it at once, with nothing left behind.
- A test checks every text and icon colour against its ground, from the tokens: 4.5 to 1 for text, 3 to 1 for icons and large titles.
- The QR code still scans with the phone in dark.
- No widget asks whether the theme is dark, which the build check already enforces.
- On a fresh install the mark spins, connects, and Welcome builds as it does today.
- On a cold start signed in, the mark spins until Home is ready, then the overlap opens onto Home with the tab bar and cards rising in. On slow data the spin holds, and it never stops short of one turn.
- After two minutes away, Rounds is the plum logo card in the app switcher and comes back with the quick load-in. After ten seconds away, no opening plays.
- A push tapped after a minute away goes straight to its screen.
- Control Center, a permission prompt and the share sheet don't bring up the plum.
- With Reduce Motion on, each of the three launch motions is a fast crossfade.
- A test proves the circles connect only once the app is ready, and nothing still looks for the top bar's mark.

### Sprint 14.5 · Hardening · after Sprint 14, before Release

The must-fix and should-fix items from the security and performance review of Dec 5, pulled forward from Sprint 15's hardening pass. They matter for the December build too: the project URL and publishable key are already public in the web invite page, so anyone can call the API today.

**Screens:** none new. Chat loads differently; nothing on screen changes.

**Builds, the database** (one migration through `/migration`, with its tests)

- One private rate check over a counter table, its limits in `app_config`. `send_message`, `create_event` (with a trigger for direct inserts), `add_expense`, `register_device` and the report insert call it. The storage insert policies cap the files in each person's folder.
- `join_group` gets a miss limit per address, like the one `invite_preview` has.
- `clear_old_chats` looks only at events that ended in the last few days, with an index on `events (ends_at)`. The birthday job uses an index on birth month and day.
- A daily job deletes cron log rows older than a week.
- An index on `group_invites.created_by`, and at most one open report per reporter and person.

**Builds, the server and the app**

- The calendar feed answers 404 to anything that isn't 48 hex characters, before it touches the database.
- Chat loads the newest 100 messages, pages older ones as you scroll up, and builds the list lazily.
- The session moves to the Keychain and Keystore, behind the auth interface. The first launch after the update carries the old session over, so nobody is signed out. A first-run flag clears it after a reinstall, since the Keychain outlives deleting the app.
- Chat copies on the phone are dropped at start-up once their chat is past its clear day.
- The email step sends a Turnstile token. The build that sends it ships first; CAPTCHA is switched on in the dashboard only after, or every build friends already have stops signing in.

**Your dashboard steps**

- The Site URL set to `https://roundsapp.net`. Can be done today.
- Leaked-password protection on, and the minimum password length 8 or more.
- Once the token build is out: Turnstile on, then the sign-in rate limit lowered.
- The calendar feed function deployed after its fix is merged.

**Tables:** a private rate counter table. `app_config` holds the limits.

**Motions:** none.

**Not yet:** deleting the seven test accounts (Release); the longer invite code, which waits for the Join board to be redrawn; Turnstile for the invite preview's overall cap; moving chat copies out of preferences into a file; device attestation and alerts on spikes; the review's Low items.

**Done when**

- Database tests prove each kind of write is refused past its limit, a sixth photo in one folder is refused, and wrong codes from one address are refused across several accounts.
- A test proves the calendar feed answers 404 to a malformed token without asking the database.
- A thread of 1,500 messages opens on the newest, scrolling up loads the rest, and none is dropped.
- After updating from Sprint 14's build, a signed-in person stays signed in, and no session is left in the app's preferences.
- With CAPTCHA on, an email sign-in without a token is refused, and the app still signs in.
- The live Site URL, leaked-password protection and minimum length are set.
- The access audit, the database tests, the Flutter tests and the build checks are clean.

### Sprint 15 · Release · Feb 1 to Feb 14

Two weeks, because part of it is waiting on Apple and Google.

**Screens:** No connection at launch, Update required.

**Builds**

- The two launch screens. At launch the app checks the connection, then the version, then sign-in. The oldest version still supported is one value on the server.
- Store listings: name, subtitle, description, the icon, and screenshots in light and dark.
- Apple's privacy answers and Google's Data safety form, which includes questions on deleting data ([Play Console help](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en-GB)).
- A hardening pass: limits on how often things can be tried, a dependency check, the full access audit, Supabase's leaked-password protection, and every motion on a mid-range Android phone.
- How reports are handled: who reads them and how fast. Apple asks apps with content from users for a way to report, a way to block, and timely responses ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), 1.2).
- The application to Google for a public release, once the closed test's 14 days are done, and the submission to App Review with the reviewer's sign-in.

**Tables:** no new ones. `app_config` holds the oldest supported version.

**Motions:** none new.

**Done when**

- Someone who has never had a test build can find Rounds on the App Store and on Google Play and install it.
- A build older than the server's oldest supported version shows Update required and can't be closed.
- A first open with no connection shows No connection. With plans saved, Home opens with the offline banner.
- A stranger can make an account, start a group and delete the account, with no help from you.

### Your calls for these sprints

Each has my default built into the plan above, so tell me which to change.

- [ ] Sign in with Google. Sprint 4 added it as groundwork, switched off, and it has no board. Default: out of the MVP. If you want it, it gets drawn first and goes in Sprint 13.
- [ ] Sign out before Sprint 11. Friends' builds have no Sign out until the week of Jan 11; until then, deleting the app signs a phone out. Default: leave it. The other way is to pull Sign out alone into Sprint 5.
- [ ] Where reports go. Default: a table you read in the Supabase dashboard, and your contact email on the store pages.
- [ ] The 12 Android testers for Google's closed test. Default: friends first, then anyone you know with an Android phone, signed up by Jan 11.
- [ ] The week of Dec 21. Default: one sprint, like every other week. Say so if you'd rather skip it and slide the rest a week.
- [ ] Sprints 0 to 4 still read Not started in the tracker further up. Say the word and I'll mark them Done.

## v2 · After version 1 is out

**Where version 1 stands on Dec 6, 2026:** Sprints 0 to 15 are built and merged, and the build is on its way to App Review, for iPhone only. Sprints 6 to 14.5 still wait on their phone steps. Marking each sprint done is yours.

v2 is one release. Its order was set on Dec 6: first what lets more people in, then what makes it Rounds, then what makes it nicer to use. The reasons are in the Vision & Roadmap.

**How v2 is built**

- Sprint branches are cut from `dev` and merge into `dev`. `main` is the release branch: a merge into it is a new build for users.
- v2 reaches `main` in one pull request from `dev`, once every sprint below has passed its phone steps.
- A fix for the live app doesn't wait for v2. It goes on `hotfix/<topic>`, cut from `main`, and is merged into `main` and then into `dev`.
- Each sprint's entry is below, written on Dec 6 ahead of its screens. Every set is drawn now. Each entry is checked again when its set is Final in the V2 Screen Plan.
- Light first (Caleb, Dec 6): a v2 screen is built against its light board, and Sprint 25 walks every one against its dark board.
- The test people stay for building v2 (Caleb, Dec 6). "Sign in as" shows in debug builds only, and each of the seven is seeded as a different case, from empty to full. Sprint 16 sets the cases up, and each later sprint adds its own data to them.

| Sprint | Feature | Screens in the V2 Screen Plan | Ready to plan? |
| --- | --- | --- | --- |
| 16 | Multiple groups | Set 1 | Yes. The screens are approved |
| 17 | One-off events and guests | Set 2 | Yes. The screens are approved |
| 18 | The website: make an event and invite friends from roundsapp.net | Set 2's web pages, plus new ones | Yes. The website preview is the basis, and its decisions were made on Dec 6 |
| 19 | Traditions | Set 3 | Yes. The screens are approved |
| 20 | Rotation and fairness | Set 4 | Yes. The screens are approved |
| 21 | Money in the event | Set 5 | Yes. The screens are approved |
| 22 | Nudges | Set 6 | Yes. The screens are approved |
| 23 | Birthday autopilot | Set 7 | Yes. The screens are approved |
| 24 | Supporting tools: carpools and circles | Set 8 | Yes. The screens are approved |
| 25 | The v2 release | The dark pass for every v2 screen, the report email and the release | After 16 to 24 |
| After v2 | Android (Caleb, Dec 6) | None new | It needs the Firebase Android app ID, an Android phone and Google's closed test |

**Motions for v2, as of Dec 6.** Version 1's motions already cover sheets, pushes, tile picks, claiming, mark as paid, switches and toasts. Nine moments are new to v2, all approved by Caleb on Dec 6, and they are on the canvas's Motion page under "v2 moments":

- Sprint 16: Motion 18 · Group switcher.
- Sprint 17: Motion 28 · Make it a round, and Motions 35 to 37 for the Secret Santa question, approved on Dec 7.
- Sprint 19: Motion 29 · Make it a tradition.
- Sprint 20: Motion 30 · The round passes.
- Sprint 21: Motion 31 · Splitting the cost.
- Sprint 22: Motion 32 · Nudge all.
- Sprint 23: Motion 27 · The birthday card opens, Motion 33 · The chip-in fills and Motion 34 · Signing the card.

Each sprint's Motions line below names its motion. Sprints 18 and 24 have none new: version 1's motions cover them.

**Carried over from version 1,** placed on Dec 6: the longer invite code (8 characters) is in Sprint 16, and the email to you when someone files a report is in Sprint 25. Anything friends ask for after the App Store release is added here.

Two things hold for every entry below. The tables are proposals: the migration decides the columns, every new table gets its access rules and tests in that migration, and the spec is updated with what is built. And a line under "Yours to decide" is a call I assumed an answer to, so the build can be planned; change any of them.

### Sprint 16 · Multiple groups

One person in several groups, moved between with the group selector. Every later v2 sprint stands on this one.

**Needs first:** nothing. Motion 18 · Group switcher was redrawn on the approved selector and approved on Dec 6.

**Screens:** set 1, all Final. Home with the group selector, and its loading, offline and couldn't-load states; the selector open; the Events, Crew and Money tabs with the selector; Manage group with Mute; Your profile; Your groups; Notifications across groups; Start or join another group; an invite link opened while already in a group.

**Builds**

- The server's one-group-per-person rule goes. Starting or joining adds a group and keeps the others.
- The group selector takes the wordmark's place in the top bar on every tab. Someone in one group keeps the wordmark.
- Picking a group changes every tab to that group, and nothing from another group shows. The app opens in the group you were last in, which is kept on the phone.
- Each row in the selector shows what's next in that group, and a number when something is waiting on you.
- No Settings tab (Caleb, Dec 7): the app keeps its four tabs and the profile circle. Mute this group sits in Manage group above Leave, reached from Crew's settings button and from your profile. Your profile gains a Your groups row; its list opens a group's Manage group over it, without switching groups.
- Mute a group: its pushes stop for you. The bell's list still fills.
- One bell for everything. Each row names its group, and tapping a row switches you there. A push does the same.
- Start or join another group opens only from the bottom of the selector, and you land in the new group.
- An invite link opened by someone signed in adds the group and keeps the others.
- Home's saved plans are kept per group, so the selector opens offline with what was last saved.
- The calendar feed stays one link and carries every group's events.
- New invite codes are 8 characters, up from 6, and show as two groups of four. A code sent before the change works until it expires. The Join field is one text field, so no board is redrawn.
- Built first, the test people's cases, in the local seed and nowhere else. Casey is brand new, with no profile. Riley has a profile and no group. Taylor is alone in a group. Jordan is in one group with a few events. Alex is in two groups. Morgan holds an invite link not yet used. Sam is in three groups, owns one, and has a full crew and a long history of events.
- The cases are added beside today's seed, so the tests that rely on it keep passing. Nothing is seeded on the live project, and the release guard still keeps "Sign in as" out of a release build.
- Ten more member colours (Caleb, Dec 7): sky, rose, lime, peach, berry, ocean, pine, cocoa, slate and butter join the five there are, so a person gets one of fifteen, picked from their account id and the same in every group. They were added to the design system that day. Their tokens are copied into the repo with the regenerated theme at the start of this sprint, and the contrast test gains the ten new pairs. A colour is worked out and not stored, so most people's colour changes once, when the list grows from five to fifteen.

**Tables:** no new ones. `memberships` gains a muted switch, and `notifications` gains its group.

**Motions:** Motion 18 · Group switcher.

**Not yet:** one-offs in the selector (Sprint 17), and the Events tab's Traditions choice (Sprint 19).

**Done when**

- Someone in two groups switches between them, and every tab shows only that group.
- Closing and reopening the app comes back to the group they were last in.
- Someone in one group sees the wordmark and no selector.
- Muting one group stops its pushes and no other group's.
- A push for another group, tapped, opens the app in that group.
- An invite link for a second group adds it, and the first is still there.
- Leaving one group leaves the others untouched.
- The access tests prove a member of one group reads nothing from a group they aren't in.
- A new invite code is 8 characters, and a 6-character code sent earlier still joins until it expires.
- Signing in as each of the seven test people on the local stack shows that person's case: no profile, no group, alone in a group, one group, two groups, an unused invite, and three busy groups.
- A person has the same colour in every group they are in, and each of the fifteen colours can be reached from an account id.

### Sprint 17 · One-off events and guests

Host an event for people outside the group. Guests answer on the web with a name, with no account and no download.

**Needs first:** nothing. All of set 2 is approved. The guest's web pages and the confirm for removing a guest were approved on Dec 6. The web pages are the guest invite from the [Rounds Website](https://claude.ai/artifact/1vjE7B96xCRtT2puZsZQU4) preview, as a real guest gets it: no sample banner, no preview footer, and Get Rounds for iPhone.

**Screens:** set 2. New event with "Who's it for" and its sheet; a one-off picked; inside a one-off, with its Event, Guests, Money and Settings tabs; the host's Guests tab; a group event with guests, and its guest list; the guest RSVP page and the guest event page on the web, at phone and computer width; "You're in" for a guest who gets the app; a one-off that's over; Make it a round.

**Builds**

- "Who's it for" is the first field on New event: this group, this group plus guests, or just a guest list. Just a guest list makes a one-off with no group, and its button reads "Create and share the link". Repeats, Bring list and Secret Santa stay on the form for all three.
- Access to an event moves to one event-level check: a member of its group, or one of its guests. The bring list, chat, costs and Secret Santa all use that check.
- One invite link per event, shared through the phone's own share sheet. Anyone with the link can answer. The host can remove a guest and make a new link, which ends the old one.
- The guest RSVP page on roundsapp.net: the event, a name, and Going, Maybe or Can't. A guest sees a count before answering and who's coming after.
- The guest event page: the details, who's coming, the bring list and the guest's share of the cost. Chat stays in the app, and the page says so. Nothing else from the group shows.
- A one-off is listed by name in the selector, under the groups. Picking it switches into it, with four tabs. See all under Who's coming switches to Guests, and the Costs row switches to Money. There is no + inside a one-off.
- A group event with guests says "The Usuals + guests" under the host, and its guest list keeps members and guests apart.
- A guest who gets the app lands on "You're in", with the answer they gave on the web already saved, then inside the one-off.
- A one-off that's over stays in the selector, marked Over, until you leave it from its Settings tab. Mute is there too.
- Make it a round, for the host of a finished one-off: a new group with the people who came. Friends who have the app are added, and the others get the group's invite link.
- The web pages get the same bot defence as sign-in: Turnstile, and limits per network address.
- Secret Santa on the event page (Caleb, Dec 7): tapping Going on an event with Secret Santa opens one question inside the same card, "Join Secret Santa too?", with I'm in and Not this year. I'm in joins: the question folds away and the Secret Santa card comes back saying You're in, and tapping it opens the wish list. Not this year folds it away and brings the card back as it is today, so joining later is one tap. Maybe and Can't go never ask. Someone already in is never asked, and someone who said Not this year isn't asked again on that event. The board is "Event detail · Going, asked about Secret Santa", with its dark twin.
- The Crew tab's birthdays become compact tiles (Caleb, Dec 8): still three across, the date as one line of text in place of the date block, the person's small avatar in the corner, and the next birthday on the sunny tint. The boards are the Crew tab in version 1 and v2, light and dark.

**Tables:** two new ones, named when they are built. One holds a guest on one event: name, answer, plus-ones, and their account once they have one. The other holds an event's invite link: its code, who made it, and when it was ended. `events` no longer needs a group.

**Motions:** Motion 28 · Make it a round, and three for the Secret Santa question, approved on Dec 7: Motion 35 · The question, Motion 36 · I'm in and Motion 37 · Not this year.

**Not yet:** making an event from the website (Sprint 18); the tradition half of Make it a round (Sprint 19); pay links on the guest's page (Sprint 21).

**Done when**

- A one-off made from "Just a guest list" opens the share sheet with its link.
- On a phone without the app, the link opens the RSVP page. A name and Going saves, and the host sees the guest at once.
- A guest sees a count before answering and names after.
- The access tests prove a guest reads that event and nothing else: no other event, birthday, balance or member list.
- After the host removes a guest and makes a new link, the old link stops working.
- A guest who installs the app lands on "You're in" with the same answer.
- A finished one-off shows as Over, and Leave takes it out of the selector.
- Make it a round creates a group with the people who came.
- A script guessing invite links is refused once it passes the limit.
- Tapping Going on a Secret Santa event shows the question, and its headline stays on one line on the smallest phone. I'm in adds you to the swap, Not this year doesn't, and someone already in isn't asked.

**Yours to decide**

- Decided Dec 6: a guest's name isn't checked. Two guests can type the same one, and the host can remove a wrong one.
- Decided Dec 6: an event's link code is 8 characters, the same length as the new invite code.

### Sprint 18 · The website: make an event from roundsapp.net

Make an event and invite friends without the app. It makes the same one-off as Sprint 17 and shares its link and guest pages.

**Needs first:** Sprint 17's tables for one-offs and guests. The decisions below were made on Dec 6, apart from the motion, which is assumed.

**Screens:** the [Rounds Website](https://claude.ai/artifact/1vjE7B96xCRtT2puZsZQU4) preview, made on Dec 6 and chosen that day as the basis. It has the home page, Create an event, the host's page, the guest invite and Your events, in light and dark, from phone to computer width. Its hand-off is in the project as `website/rounds-website-handoff-2026-12-06.md`.

**Builds**

- The preview's files move into `web/` on a branch. It has no build step and no libraries.
- Its one data file changes from the browser's own storage to Supabase: making a one-off, reading it, a guest's answer, and the bring list. Until then an invite opens only in the browser that made the event.
- The host signs in at "Create and share the link", with the same email link and code, or with Apple. The event belongs to their account, so it is in the selector when they open the app.
- The invite link is roundsapp.net/e/ and the event's code. It opens the app when the app is installed, and the guest invite page when it isn't.
- The guest invite page is the same page Sprint 17 builds, so it is built once.
- The home page's button leads to Create an event, and its App Store button goes live.
- Turnstile on creating and on a guest's answer, and limits on how many events one account and one network address can make.
- Three changes from the preview: the headlines use the app's type, the end time comes off the form, and the event's code is 8 characters.

**Tables:** no new ones.

**Motions:** none.

**Not yet:** everything else stays in the app: group events, chat and Secret Santa, which needs accounts for the draw. A guest's share of the cost comes with Sprint 21.

**Done when**

- Someone with no app makes an event on a laptop, signs in, and gets a link to share.
- A friend opens that link on a phone and answers on Sprint 17's RSVP page.
- The host sees the answer on the web page, and in the app after signing in there with the same account.
- A script making events is refused once it passes the limit.

**Yours to decide**

- Decided Dec 6: a host on the web needs an account, so the event has an owner to open it in the app later.
- Decided Dec 6: the website uses the app's type. Bricolage Grotesque stays for the wordmark only.
- Decided Dec 6: an event has a start time only, on the web as in the app.
- Decided Dec 6: the event's code is 8 characters, the same as the new invite code, not the preview's 10.
- Motion, still open: in the preview the hero replays each time you come back to the home page, and confetti shows in three places. I assumed the hero plays once a visit and confetti shows once, when the link is made.

### Sprint 19 · Traditions

An event that comes back every year carries last year with it. This is the "it remembers" sprint.

**Needs first:** nothing. Set 3 was approved on Dec 6.

**Screens:** set 3, Final. A past event with Make it a tradition, and its sheet; the tradition page; this year's draft; the Events tab's Traditions choice; Home when a tradition is due; Secret Santa host setup with no repeats.

**Builds**

- Any past event can be made a tradition, and an event set to repeat every year becomes one. A tradition is yearly.
- The tradition page shows every year of it: who hosted, who came and what was brought.
- The Events switch gains a third choice, Traditions, beside Upcoming and Past.
- Four weeks before a tradition is due, a card shows on Home for the next host. It opens the create form filled in from last year: the name, place, note and bring list. The host confirms or changes it.
- Secret Santa, no repeats: a switch in host setup. With it on, last year's pairs can't draw each other again. The host sees it as a rule and never as names, and only the draw on the server reads last year's pairs.
- The tradition half of Make it a round, from Sprint 17, opens the same sheet.

**Tables:** one new one for a tradition, named when it is built: its group, its name and when in the year it falls. Each year's event points at it through the series it already has on `events`. `secret_santa` gains the no-repeats switch.

**Motions:** Motion 29 · Make it a tradition.

**Not yet:** choosing the next host by rotation, which is Sprint 20. Until then the card goes to last year's host.

**Done when**

- A past Friendsgiving made a tradition shows each of its years, with host, guests and bring list.
- Four weeks ahead, the card shows on the next host's Home and on nobody else's.
- Confirming the draft makes this year's event with last year's bring list, unclaimed.
- With no repeats on, a test runs the draw many times and never pairs last year's giver with last year's receiver.
- When no draw can satisfy the rule, the host is told, and nothing is drawn.
- The access tests prove nobody, the host included, can read last year's pairs.

**Yours to decide**

- Decided Dec 6: the card goes to last year's host until rotation exists.

### Sprint 20 · Rotation and fairness

"Whose round is it?" for a repeating event. One month can be game night and the next bonfire night. Only the host rotates, and whoever hosts picks what that night is (Caleb, Dec 6).

**Needs first:** nothing. Set 4 was approved on Dec 6.

**Screens:** set 4, Final. Home with whose round it is; Home when it's your round to host; this round's draft; Hosts take turns, with the order; the repeating event's page, with who is next and each past night.

**Builds**

- A repeating event gains one switch, Hosts take turns, with the order of hosts and who sits out. Only the group's owner can change the order (Caleb, Dec 6).
- Home shows whose round it is for the next one. When it's yours, the card offers Plan it and Skip my turn.
- Plan it opens this round's draft: the New event form with last time's day and time. The host names the night and sets the place, then sends it to the group.
- After someone hosts, they go to the bottom of the order.
- The repeating event's page shows who hosts next, then each past night with its name and who hosted. It shows only who is next, not the whole order.
- Skip passes a turn to the next person, and Swap trades two people's turns. Only the group's owner and the person whose turn it is can do either (Caleb, Dec 6). Everyone else sees no Skip or Swap, and the server refuses it from them.
- A yearly tradition can have hosts take turns the same way, so Sprint 19's draft card goes to the next host in the order.

**Tables:** one new one, named when it is built: the order of hosts for a repeating event, with who sits out. `events` already records who made each one, which is its host.

**Motions:** Motion 30 · The round passes.

**Not yet:** rotations for driving or paying. They were in the first draft and are dropped. A rotation inside a one-off also waits.

**Done when**

- Turning on Hosts take turns for a monthly event, with five people in order, shows the first person's round on everyone's Home.
- That person sees Plan it, names the night, and the event goes out under that name.
- After that night is over, Home names the next person in the order.
- Skip my turn moves to the next person, and the event's page shows the skip.
- The owner can skip or swap anyone's turn. The person whose turn it is can skip or swap their own.
- Someone who is neither sees no Skip or Swap, and the access tests prove the server refuses it from them. The same tests prove only the owner can change the order.
- Someone who leaves the group drops out of the order, and it closes up.
- The event's page lists each past night with its own name and who hosted.

**Yours to decide**

- Decided Dec 6: only the group's owner and the person whose turn it is can skip or swap a turn, and only the owner can change the order.
- Decided Dec 6: anyone making a repeating event can turn Hosts take turns on, and the order starts as everyone in the group.
- Decided Dec 6: whoever's round it is names the night and sets the place, from a card on Home that shows as soon as the last night is over.
- Decided Dec 6: after hosting, a person goes to the bottom of the order, and someone can sit out of the order without leaving the group.

### Sprint 21 · Money in the event

Version 1 has the Money tab. v2 moves money into the event itself. Rounds still never moves the money.

**Needs first:** nothing. Set 5 was approved on Dec 6.

**Screens:** set 5, Final. The cost per person on New event, and on the event page before you answer; the split offered on the host's Home, and the split itself; your share on the event, with the pay links; a guest's share on the website's guest invite page.

**Builds**

- The host can put an estimated cost per head on the form. Everyone sees it on the event before they answer.
- When the event ends, the host is offered a split among the people who came.
- Your share shows on the event page, with the pay links one tap away.
- A guest's share shows on the guest's web page, with the host's pay links. A guest can be part of a split.
- Marking paid, undo and the balances work as they do today.

**Tables:** no new ones. `events` gains the estimate, and `expense_shares` can point at a guest.

**Motions:** Motion 31 · Splitting the cost. An amount fades to its new value and never counts up.

**Not yet:** uneven splits, netting across events and partial payments.

**Done when**

- An estimate set on the form shows on the event page and on the guest's web page before an answer is given.
- After the event ends, the host's split offer lists exactly the people who came.
- A member's share opens Venmo or Cash App with the amount filled in, and Zelle copies the handle.
- A guest with no app sees their share and the host's pay links on the web page.
- The amounts in a split add up to the total, to the cent.

**Yours to decide**

- Decided Dec 6: only the host can mark a guest's share paid, since a guest on the web has no account to mark it with.

### Sprint 22 · Nudges

The app does the awkward asking: unpaid balances, missing RSVPs and unclaimed things on the bring list. Version 1 already nudges for RSVPs and lets you nudge one person about money.

**Needs first:** nothing. Set 6 was approved on Dec 6.

**Screens:** set 6, Final. The way in on the host's event page; the one view of who hasn't, and the same view after a nudge; the host's choices for automatic nudges; what each push says; the switch in the group's Settings tab.

**Builds**

- One host view per event of who hasn't answered, paid or claimed, with one Nudge for all of them. It opens from the host's event page, and someone on two lists gets one push.
- Automatic nudges: the host chooses what Rounds asks about by itself for an event, and how often at most: once a day, every 2 days or once a week. It is set from the same view. Rounds asks three times at most for each thing, and answers and the bring list stop when the event starts (Caleb, Dec 6).
- The words of each push: polite, and never an amount on the lock screen.
- The person on the receiving end can turn nudges down for a group, in its Settings tab. A muted group sends none. The host is not told who turned them down.
- Today's limit stays: one nudge of a kind, for the same two people and event, every 24 hours at most.

**Tables:** no new ones. `nudges` gains a kind for the bring list and a mark for automatic ones, `events` gains its automatic-nudge choices, and `memberships` gains the switch that turns nudges down.

**Motions:** Motion 32 · Nudge all.

**Not yet:** nudges by text or email. A guest with no app can't be nudged, because there is nowhere to send it.

**Done when**

- The host's view lists exactly the people who haven't answered, haven't paid and haven't claimed.
- One tap nudges all of them, and each gets one push.
- A second tap inside 24 hours sends nothing and says why.
- With automatic nudges on, a push goes out by itself, and never more often than the host's limit, or more than three times for one thing.
- Someone who turned nudges down for the group gets none from it, and still gets event reminders.
- No push shows an amount on the lock screen.

**Yours to decide**

- Decided Dec 6: automatic nudges are off until the host turns them on for an event.

### Sprint 23 · Birthday autopilot

Everything here is hidden from the birthday person until the day.

**Needs first:** nothing. Set 7 was approved on Dec 6. The card's tilt, its confetti and the display text style were added to the design system that day, and the app's theme picks them up in this sprint.

**Screens:** set 7, Final. The heads-up card on Home and the two pushes; the wishlist on your own profile and as friends see it; starting a chip-in, the chip-in and chipping in; signing the group card, and the card opened on the day; the birthday plan page. Motion 27, the birthday person opening the card, was approved on Dec 6.

**Builds**

- A heads-up card and push for everyone but the birthday person, about two weeks ahead.
- A wishlist on your profile, as link tiles. Friends claim one, and you never see who claimed what.
- A gift chip-in: one gift, a target and who's in. It is paid through the organiser's pay links, so Rounds still never moves the money.
- A group card that everyone signs. The birthday person opens it on the day.
- A birthday plan: one page per birthday that holds the chip-in, the card and the claims. Rounds opens it by itself two weeks ahead. The birthday person never sees it: on the day they get the card and nothing else.
- The hiding is done by the access rules on the server, not by the app leaving things out.

**Tables:** about five new ones, named when they are built: wishlist items, their claims, the birthday plan, the chip-in with who's in, and the card's messages.

**Motions:** Motion 27 · The birthday card opens, Motion 33 · The chip-in fills and Motion 34 · Signing the card.

**Not yet:** affiliate links on wishlist items, which the roadmap lists under making money.

**Done when**

- Two weeks ahead, everyone in the group but the birthday person gets the heads-up.
- The access tests prove the birthday person can't read the plan, the claims, the chip-in or the card before the day.
- A claimed wishlist item shows as taken to friends, and unchanged to its owner.
- On the day, the birthday person opens the card with every message in it.
- A chip-in shows who's in and what's left, and opens the organiser's pay links.

**Yours to decide**

- Decided Dec 6, with set 7: one birthday plan per person per group. Someone in two groups would get a plan, a card and a chip-in from each.

### Sprint 24 · Supporting tools: carpools and circles

Two small tools. The roadmap's other two, polls and the bring list, shipped in version 1.

**Needs first:** nothing. Set 8 was approved on Dec 6, and the round circle mark was added to the design system that day.

**Screens:** set 8, Final. The Rides row on the event, who's riding with whom, and offering a ride; circles on the Crew tab, one circle, making one, Who's it for with the group's circles, and New event for a circle.

**Builds**

- Carpools on an event: offer a ride with a number of seats, take a seat, and see who's riding with whom. It works the way the bring list does. Every event has a Rides row, with no switch for it on New event, and a ride is its seats and one note.
- Circles: a smaller set of people inside a group. Anyone in the group can make one, only the people in it can see it, and whoever started it edits it. "Who's it for" on New event gains the group's circles, so an event can invite just them.
- Leaving the group takes you out of its circles and gives up your seat or your ride.

**Tables:** four new ones, named when they are built: a ride, its seats, a circle and the people in it. `events` gains the circle it is for.

**Motions:** none new. Version 1's motions cover the sheets, the tile picks and claiming a seat.

**Not yet:** maps and routes for a ride, and a circle that spans groups.

**Done when**

- A ride with three seats takes three riders, and a fourth is refused.
- A driver who can't go any more frees every seat, and each rider gets a push.
- An event made for a circle reaches the people in it and nobody else.
- The access tests prove someone outside the circle can't read that event.

**Yours to decide**

- Decided Dec 6: circles stay in v2, and an event for a circle is hidden from the rest of the group.

### Sprint 25 · The v2 release

Every v2 screen checked in dark, the last piece carried over from version 1, and v2 sent to the App Store as one release.

**Needs first:** Sprints 16 to 24 merged into `dev` with their phone steps passed. The dark boards on the canvas's V2 · Dark page were approved on Dec 6.

**Screens:** every v2 app screen, in dark: 71 boards on the canvas's V2 · Dark page, made on Dec 6 from the approved light boards.

**Builds**

- Each v2 screen is walked against its dark board, set by set, and fixed where it differs. The dark theme itself was built in Sprint 14, so this is a check and not new theme work.
- The new tints get the same contrast test as the rest: the birthday card's notes and confetti, the cost and share amounts, and the group selector.
- The guest's web pages follow the browser's light or dark setting, as the website does.
- An email to you when someone files a report, sent by the server through the same mail service as sign-in.
- Each migration from Sprints 16 to 24 is checked against the version 1 app before it goes live. Where one would break version 1, the minimum version is raised so those phones show Update required.
- The store listing for v2: new screenshots, the What's New text, and the privacy answers checked again for guests and the website.
- The release itself: `/ship-check` and `/rls-audit`, then one pull request from `dev` into `main`. You ask for it and you merge it. The migrations go to the live project with a dry run first, and that step is yours.

**Tables:** no new ones.

**Motions:** none new. Every v2 motion is watched once with Reduce Motion on.

**Not yet:** Android, which comes after v2, and everything in v3.

**Done when**

- Every v2 screen in the design index has been walked in dark on an iPhone.
- Switching the phone between light and dark on a v2 screen changes it at once, with nothing left behind.
- The contrast test covers the new tints and passes.
- Every v2 motion has been watched in light, in dark and with Reduce Motion on.
- A report filed from a test account reaches your inbox.
- A phone still on version 1 either works against the new database or shows Update required.
- `/ship-check` is clean and the full access audit finds no must-fix.
- The pull request from `dev` into `main` is merged by you, and the build is with App Review.

**Yours to decide**

- I assumed the report email goes to your contact address and says what kind of thing was reported and in which group, without quoting it.
- I assumed v2 goes out as version 2.0.

## v3 · After v2 and Android

v3's job in the roadmap is "it plans for you": Rounds uses a group's history, shows up outside the app and pays for itself. This part was written on Dec 6, 2026, before any v3 screen is drawn, so every entry is a first pass and is checked again when its screens are approved.

**Decided Dec 6 (Caleb)**

- Memories come first: photos, the timeline and Wrapped.
- Rounds+ is a yearly group pass. One person pays and the whole group unlocks it.
- v3 ships as several smaller releases, 3.1 to 3.5, not one big one.
- Drift nudges are decided later. They have no sprint.

**How v3 is built**

- It starts after the v2 release and after Android is out.
- Sprint work goes on `dev`, as in v2. Each release is a pull request from `dev` into `main`, opened when you ask for it, after the ship check.
- No screens exist yet. Each feature's screens are drawn and approved first, one set at a time, in a V3 Screen Plan like v2's.
- Because the releases are small, each set is drawn in light, dark and motion before its sprint, and the sprint builds all three. There is no separate dark and motion sprint at the end.
- Photos are the first cost that grows with use. The roadmap moves Supabase to the Pro plan at public launch, which covers them at this size.
- Release 3.4 is the first code outside Flutter. Widgets, Live Activities and the share extension are written in Swift. That needs a rule file for Swift, the design tokens generated for Swift too, and a Mac build in CI.

| Sprint | Feature | Release | What it needs first |
| --- | --- | --- | --- |
| 26 | Photo album per event | 3.1 · Memories | Its screens. Supabase on Pro before friends upload |
| 27 | Group timeline | 3.1 · Memories | Sprint 26 |
| 28 | Rounds Wrapped | 3.1 · Memories | Its screens, and a group with most of a year behind it |
| 29 | Rounds+ group pass | 3.2 · Rounds+ | Apple's Paid Apps agreement, and your calls on price and what it unlocks |
| 30 | Themes | 3.2 · Rounds+ | Sprint 29 |
| 31 | Calendar-aware polls | 3.3 · It plans for you | Its screens |
| 32 | Who's free tonight | 3.3 · It plans for you | Its screens |
| 38 | Event templates (added Dec 6) | 3.3 · It plans for you | Its screens. The parked Motion 17 is the starting point |
| 33 | Home-screen widgets | 3.4 · Lives where you are | The Swift setup |
| 34 | Live Activities on event day | 3.4 · Lives where you are | Sprint 33, and carpools from Sprint 24 |
| 35 | Share into Rounds | 3.4 · Lives where you are | Sprint 33 |
| 36 | Trips: the plan | 3.5 · Trip mode | Its screens |
| 37 | Trips: the money | 3.5 · Trip mode | Sprint 36 |

**Already built in v2:** the roadmap's smart suggestions ("Friendsgiving is in 4 weeks, it's Jordan's turn, here's a draft"). Traditions draft this year's event four weeks ahead in Sprint 19, and the rotation says whose turn it is in Sprint 20.

**On the list, with no sprint yet**

- Drift nudges ("You haven't seen the frisbee crew in 6 weeks"). Decide later (Caleb, Dec 6).
- Affiliate links on wishlist items. They need an affiliate account and a clear disclosure.
- A tip jar, one-time theme packs and the printed yearbook.
- An iMessage app, beyond the share extension in Sprint 35.
- Widgets and live updates on Android.

### Sprint 26 · Photo album per event

One shared album per event. The chat is deleted when the event ends; the photos stay.

**Needs first:** the album's screens drawn and approved. Supabase on the Pro plan before friends upload.

**Screens:** not drawn. A Photos row on the event; the album; one photo, full screen; adding photos.

**Builds**

- Anyone on the event can add photos from the phone's own photo picker or camera, during the event and after.
- Photos are made smaller on the phone before upload, with a small copy for the grid.
- You can remove your own photo. The host can remove any. A photo can be reported, the way a message can.
- The files sit in a private bucket. A photo is readable only by someone who can open its event, and that is checked on the server for the file as well as the row.
- A cap on photos per event, kept as a setting. Rounds+ lifts it in Sprint 29.

**Tables:** one new one, named when it is built: a photo, with its event, who added it and its file. One new storage bucket.

**Motions:** none until the set is drawn.

**Not yet:** video, comments or reactions on a photo, tagging people, and guests adding photos from the web.

**Done when**

- A photo added by one person shows for everyone on the event, and for nobody else.
- The access tests prove someone outside the event can't read the row or the file.
- Removing a photo deletes its file.
- When the event ends the chat is gone and the album is still there.
- A report on a photo reaches you the way a report on a message does.

**Yours to decide**

- The free cap. I'd start at 30 photos per event, with nothing ever deleted.
- Whether a guest on the web can see the album. I assumed yes, after they answer.

### Sprint 27 · Group timeline

Every night the group has had, year after year, in one place.

**Needs first:** Sprint 26, so the timeline has photos to show.

**Screens:** not drawn. The Events tab's Past choice becomes the timeline: a year heading, then each event with its host, who came and a strip of photos.

**Builds**

- Past events grouped by year, newest first, loaded a page at a time.
- Each event shows its host, how many came and up to three photos. Tapping it opens the past event.
- A tradition's events link to its tradition page from Sprint 19.
- It shows only what you could already open. An event for a circle you're not in stays hidden, and one-offs are not in a group's timeline.

**Tables:** none new.

**Motions:** none until the set is drawn.

**Not yet:** search, a map, and one timeline across all your groups.

**Done when**

- The timeline lists every past event of the group that the person can open, and no others.
- A group with two hundred past events scrolls without a stall on an older phone.
- An event that runs past midnight on New Year's Eve sits under the year it started in.

### Sprint 28 · Rounds Wrapped

An end-of-year recap for each group: top host, longest streak, best-attended night.

**Needs first:** the recap's screens drawn and approved. A group needs enough of a year to recap. I assumed at least five events.

**Screens:** not drawn. The card on Home that opens it; the recap, one stat to a screen; sharing one screen.

**Builds**

- The stats are worked out on the server for one group and one year: who hosted most, the longest run of a repeating event, the best-attended night, the most-brought thing and how many photos were added.
- It opens from a card on Home in December and stays through January.
- Any screen can be shared as a picture through the phone's own share sheet.
- Only kind stats. Nothing ranks who came least, and no money appears.
- The free recap is the first three stats. Rounds+ shows all of them, from Sprint 29.

**Tables:** one new one, named when it is built: a group's recap for a year, so it is worked out once.

**Motions:** none until the set is drawn. Text never changes size, so a number fades in and does not grow.

**Not yet:** a recap across all your groups, and music.

**Done when**

- Each stat matches a count done by hand on a test group.
- A group with fewer than five events that year gets no card.
- The shared picture is the screen as shown, with the group's name and the year.
- With Reduce Motion on, each screen crossfades.

**Yours to decide**

- The dates. I assumed it opens on Dec 15, counts the year so far, and is worked out again on Jan 1.

### Sprint 29 · Rounds+ group pass

The paid tier. One person pays for a year and the whole group is unlocked. Planning stays free.

**Needs first:** the Paid Apps agreement, banking and tax forms in App Store Connect; enrolment in Apple's Small Business Program; and terms of use on the website beside the privacy policy. Where Android is out, the same in Google Play.

**Screens:** not drawn. What Rounds+ adds, with the price and Buy; the group's Settings tab showing who holds the pass and until when; the locked state on photos and on Wrapped.

**Builds**

- A yearly subscription sold through Apple's in-app purchase, and Google Play's where Android is out. One person buys it for one group, and everyone in that group is unlocked.
- The store tells the server about a purchase, a renewal, a refund or a lapse. Only the server writes the group's pass. The app can read it and never write it.
- Restore purchases, which App Review asks for.
- What it unlocks: no cap on photos per event, the full Wrapped, and themes from Sprint 30.
- A lapse deletes nothing. The group goes back to the free limits, and what is over them is kept and locked.

**Tables:** two new ones, named when they are built: a group's pass, and the store's messages about it.

**Motions:** none until the set is drawn.

**Not yet:** a monthly price, a pass that covers all of one person's groups, gifting a pass, and promo codes.

**Done when**

- A test purchase unlocks every member of the group within a minute.
- A refund or a lapse locks it again, and no photo is deleted.
- Restore works on a second phone signed in as the buyer.
- The access tests prove a member can't write the pass.
- The purchase screen shows the price, the renewal terms, and links to the terms and the privacy policy.

**Yours to decide**

- The price. The roadmap's placeholder is $19.99 a year.
- One pass per group. Someone in three groups would pay for each one they want unlocked, unless another member already has.
- A free trial. I assumed none.

### Sprint 30 · Themes

A group picks its own colours. It is the first Rounds+ extra that isn't a limit lifted.

**Needs first:** Sprint 29. The themes drawn in the design system, each in light and dark.

**Screens:** not drawn. The theme picker in the group's Settings tab.

**Builds**

- A small set of themes. Each is a full set of colour tokens in light and dark, generated from the design system like the default.
- The group's owner picks one, and everyone sees it inside that group.
- Every theme passes the same contrast checks as the default.

**Tables:** none new. The group gains its theme.

**Motions:** none until the set is drawn.

**Not yet:** custom colours, and a theme per person.

**Done when**

- Switching theme changes every screen inside the group and nothing outside it.
- Each theme passes the contrast check in light and in dark.
- A group whose pass lapses goes back to the default theme.

**Yours to decide**

- Whether themes are worth a sprint. They are in the roadmap's Rounds+ list, and this is the one I'd drop first.
- Who picks. I assumed the group's owner.

### Sprint 31 · Calendar-aware polls

A poll to find a date shows who is free, without anyone typing it in.

**Needs first:** its screens drawn and approved.

**Screens:** a first look was drawn on Dec 6 on the canvas's V3 page, to see what it could look like. It is not approved. The poll with how many are free under each date; the switch in Settings that lets Rounds use your calendar; the phone's own permission prompt. The first look adds two things for you to judge: an offer card on the first poll you open, and a calendar's answer standing in for someone who hasn't answered yet.

**Builds**

- With your permission, the phone reads its own calendars for the poll's dates and marks you free or busy on each one. It works with any calendar the iPhone already shows, Google's included.
- Only free or busy leaves the phone. Event names and details never do.
- Your mark is a suggestion. Your own vote still wins when you tap.
- It is off until you turn it on, and off again in one tap.

**Tables:** none new. A poll answer gains whether the calendar said free or busy.

**Motions:** none until the set is drawn.

**Not yet:** signing in to Google to read a calendar that isn't on the phone, suggesting dates before a poll exists, and writing events back to a calendar beyond today's calendar feed.

**Done when**

- With the switch on, a new poll shows you as busy on a date where your calendar has an event.
- What is sent holds a date and free or busy, and nothing else.
- With the switch off, or permission refused, a poll works as it does today.
- The permission prompt is the phone's own, and it appears only when the switch is turned on.

### Sprint 32 · Who's free tonight

A switch for spontaneous nights, with no event to make first.

**Needs first:** its screens drawn and approved.

**Screens:** not drawn. The switch on Home; Home when others are free; the push.

**Builds**

- "I'm free tonight" on a group's Home. It shows to that group and clears itself at 3 AM.
- When three or more are free, the group gets one push that night.
- "Make it a plan" starts New event for tonight, with those people already Going.
- A muted group sends nothing, and the push follows the nudge limits from Sprint 22.

**Tables:** one new one, named when it is built: who is free, in which group, on which night.

**Motions:** none until the set is drawn.

**Not yet:** tomorrow or this weekend, and where anyone is.

**Done when**

- A mark set at 6 PM is gone the next morning.
- The third person turning it on sends one push, and the fourth sends none.
- Someone who muted the group gets no push.
- Make it a plan creates tonight's event with the free people as Going.

**Yours to decide**

- How many free people send the push. I assumed three.

### Sprint 33 · Home-screen widgets

The next event or birthday on the home screen, without opening the app.

**Needs first:** the Swift setup: a rule file for Swift, the design tokens generated for Swift, and a Mac build in CI. The widgets drawn at the phone's own sizes, in light and dark.

**Screens:** not drawn. Next event, small and medium; next birthday, small.

**Builds**

- Two widgets written in Swift, since Flutter can't draw them. The app hands them a small snapshot each time it syncs.
- Tapping a widget opens that event or that person.
- A birthday widget never shows a plan, a chip-in or a card.
- Signed out, a widget shows the logo and nothing about anyone.

**Tables:** none new.

**Motions:** none. Widgets don't animate.

**Not yet:** lock-screen widgets, widgets on Android, and a widget that updates while the app is closed.

**Done when**

- The widget shows the same next event as Home, once the app has been opened.
- An event cancelled in the app is gone from the widget the next time the app syncs.
- Tapping it opens the right event from a cold start.
- Every colour and size in the widget comes from the generated tokens.

### Sprint 34 · Live Activities on event day

On the day, the lock screen shows who's on the way and who's driving whom.

**Needs first:** Sprint 33's Swift setup, and carpools from Sprint 24.

**Screens:** not drawn. The lock-screen banner; the Dynamic Island's small and expanded shapes; "On my way" on the event.

**Builds**

- From two hours before an event you're Going to, until it starts: its name, time and place, how many are on the way, and your ride if you have one.
- "On my way" on the event page. Tapping it updates everyone else's banner.
- Updates come by push from the server, so the banner changes while the app is closed.
- It ends by itself when the event starts, and it can be turned off in Settings.

**Tables:** two new ones, named when they are built: who is on the way, and each phone's address for banner updates.

**Motions:** the phone's own.

**Not yet:** anyone's location, a map or an arrival time, and the same on Android.

**Done when**

- The banner appears two hours ahead for someone who is Going, and not for someone who isn't.
- "On my way" on one phone changes the count on another within a minute.
- No location is asked for, sent or stored.
- With the setting off, no banner appears.

### Sprint 35 · Share into Rounds

A plan that starts in a chat lands in Rounds.

**Needs first:** Sprint 33's Swift setup.

**Screens:** not drawn. Rounds in the phone's share sheet; the small sheet it opens; New event, filled in.

**Builds**

- A share extension written in Swift. Sharing a message, a link or a place to Rounds starts New event with it as the name, the note or the place.
- You pick the group, or a one-off, and finish in the app.
- Nothing is saved until you send the event.

**Tables:** none new.

**Motions:** the phone's own.

**Not yet:** an iMessage app with its own bubbles, and reading a date out of a message.

**Done when**

- Sharing a link from Safari opens New event with the link in the note.
- Sharing a place from Maps fills in Where.
- Cancelling leaves nothing behind.
- Signed out, the extension says to open Rounds first.

### Sprint 36 · Trips: the plan

An event that lasts for days: where you're staying, what happens each day, and what to pack.

**Needs first:** its screens drawn and approved.

**Screens:** not drawn. New event with an end date; the trip's page with Days, Stay and Packing; one day; adding to a day.

**Builds**

- An event can run over several days. That makes it a trip.
- Stay: where you're sleeping, its address, check-in and check-out, and a link.
- Days: each day's list of things, with a time, a name and a note. Anyone on the trip can add to it.
- Packing: shared things work like the bring list, claimed by one person. Your own list is private.
- RSVP, chat, rides and photos work as on any event.

**Tables:** about three new ones, named when they are built: the stay, a thing on a day, and a packing item.

**Motions:** none until the set is drawn.

**Not yet:** booking anything, flights, maps and routes, and a trip that spans groups.

**Done when**

- A three-day trip shows three days, in the trip's own time zone.
- A shared packing item can be claimed once, like a bring-list item.
- Your own packing list can't be read by anyone else.
- Someone who isn't on the trip can't read its days or its stay.

### Sprint 37 · Trips: the money

Many costs over several days, and one number each at the end.

**Needs first:** Sprint 36.

**Screens:** not drawn. The trip's Costs with a running total; adding a cost and who it was for; settling up at the end.

**Builds**

- Any number of costs on one trip, each with who paid and who it was for.
- One balance per person for the whole trip: what you owe or are owed across every cost on it.
- Settling up at the end suggests the fewest payments, each through the other person's pay links.
- Rounds still never moves the money.

**Tables:** none new. This is the first place balances are netted, and only within one trip.

**Motions:** none until the set is drawn.

**Not yet:** other currencies, uneven shares by amount, and netting across events that aren't trips.

**Done when**

- The balances on a trip add up to zero, to the cent.
- A person left out of one dinner isn't charged for it.
- Settling up never suggests more payments than the number of people, less one.
- Marking a payment paid updates both people's balances.

**Yours to decide**

- Whether trips come last. They are the biggest part of v3, so I put them after the releases that are quicker to ship.

### Sprint 38 · Event templates

Start an event from a template, so a game night or a dinner comes with its usual details. Caleb moved it into v3 on Dec 6, from the parked Motion 17. It is numbered after the others because it was added later, and it is built with release 3.3.

**Needs first:** its screens drawn and approved. Motion 17 · Template picker is the starting point, redrawn on v2's New event.

**Screens:** not drawn. "What are we planning?" as the first step of New event, and the details step with the template carried in.

**Builds**

- New event opens on "What are we planning?": a short list of templates, and Start from scratch.
- A template fills in the event's name and what it comes with, such as a bring list or a cost per person. Everything it fills in can be changed.
- The templates are Rounds' own, a short fixed list that ships in the app.
- "Who's it for" and the rest of the form stay as v2 built them.

**Tables:** no new ones.

**Motions:** Motion 17 · Template picker, redrawn with its set.

**Not yet:** saving your own event as a template, and templates shared between groups. A tradition already repeats a past event (Sprint 19).

**Done when**

- Picking a template and tapping Continue opens the details with its name and extras filled in.
- Start from scratch opens the form as it is today.
- A filled-in detail that is changed stays changed, and the event is made with it.
- With Reduce Motion on, the step changes with the fast crossfade.

**Yours to decide**

- Which templates ship. I assumed a short list such as dinner, game night, movie night and a birthday.
- Whether the picker is a step before the form or a row on it. I assumed a step, as Motion 17 draws it.

## How every sprint runs

Every sprint takes the same seven steps, so a new chat can pick one up cold.

1. Read two things first: the last hand-off note, and this plan's entry for the sprint. Nothing else should be needed to start.
2. Schema first. One migration with the sprint's tables, their row-level security, and tests for who can read what.
3. Build the feature's screens in the same sprint, from the Final board files and build notes in the repo's design folder.
4. Keep to the build rules, checked by CI wherever a machine can check them:
    - No hardcoded values. Colors, sizes, spacing and durations come from the theme.
    - No fixed widths or heights. Every screen holds on a small and a large phone.
    - Files stay short and each does one job.
    - The phone's own screens for pickers, the share sheet, permission prompts and the keyboard.
    - Text never changes size inside a motion, and Reduce Motion gets the fast crossfade.
    - Unused code and name changes wait for your say-so.
5. Run the sprint's "Done when" list on real phones, not only the simulator.
6. Write the hand-off note into the repo as `docs/sprints/sprint-N.md`.
7. You confirm, and the sprint's status here changes to Done.

The hand-off note has six short parts:

- What was built, screen by screen.
- What was left out, and why.
- Schema changes, by migration name.
- Decisions made along the way that aren't in the plan yet.
- Known bugs and rough edges.
- Where the next sprint picks up: its first three tasks.

## Risks, and the choices that are yours

Building sign-in last gives a clean build order and costs margin at the end, so what gets cut is decided now and not on December 14.

| Risk | What it costs | Fallback |
| --- | --- | --- |
| Friends have the app for three days, not eleven | Install or email trouble shows up on Dec 15 with little time left | Send the build to one friend on Dec 14. Move the draw a few days if the swap date allows |
| Apple enrolment is still pending in mid-December | No TestFlight build on Dec 15 | None for iPhone friends, which is why enrolment starts today |
| App Review holds or rejects the first TestFlight build | iPhone friends can't install in time | Add them as internal testers: up to 100 App Store Connect users. Apple's page describes review only for outside testers ([App Store Connect help](https://developer.apple.com/help/app-store-connect/test-a-beta-version/overview-of-testflight/)) |
| Sign-in codes land in spam or arrive late | Friends can't get in | Sender and DNS in place by Dec 8. Test Gmail, iCloud and Outlook addresses on the first day of Sprint 4 |
| The stand-in turns into a shortcut around the access rules | Sprint 4 becomes a rewrite | Test people are real accounts from Sprint 0, so every rule on who can read what is real all along |
| A sprint runs over | The draw date | Cut in this order: motions down to the crossfade, the Events tab (reach the event from Home), Edit event, link tiles (note only) |
| The draw leaks a match | The whole point of the feature | The read-as-each-person check in Sprint 3 gates the draw, and it is run again on real accounts in Sprint 4 |

Three things are never cut: the pairs who can't draw each other, the tap to reveal, and the tests on who can read a match.

These seven choices are yours. Each has my default built into the plan above, so tell me which to change.

- [ ] "Last" means the last December sprint, so friends still draw on Dec 18. If you meant after the whole MVP, the December draw runs on test people only, or moves.
- [ ] Sign-in in December is the emailed code only. Sign in with Apple and the link come in sprint 13, so Welcome shows two buttons until then.
- [ ] No pushes in December. You tell the group when names are drawn.
- [ ] Android in December depends on your friends' phones. If nobody has one, Google Play waits.
- [ ] iPhone friends install from a TestFlight link, after one App Review that now falls in the last week. Adding each friend to your App Store Connect skips that wait.
- [ ] Light theme only in December, even on a phone set to dark.
- [ ] December 18 is the draw date. If the swap is late enough to allow a few more days, say so and the fix days grow.
