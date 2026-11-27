# Rounds sprint plan

> Mirror of the claude.ai doc "Rounds Sprint Plan" (revision 28, copied Nov 27, 2026).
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
| Sprint 0 · Foundations | An empty Rounds with its theme, three tabs and seven test people to sign in as | Not started |
| Sprint 1 · Crew and invites | Two test people on two phones in one group, joined by a code | Not started |
| Sprint 2 · Events and RSVP | The swap is an event and every test person can answer | Not started |
| Sprint 3 · Secret Santa | A full draw and reveal among the test people | Not started |
| Sprint 4 · Sign-in for real | Real accounts by emailed code, and the build on friends' phones | Not started |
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

## After December

Eleven more sprints finish the MVP, in this order. They get dates once December shows how long a sprint really takes.

| Order | Sprint | What it finishes | Why here |
| --- | --- | --- | --- |
| 5 | Events, finished | Repeats, guest list, plus-ones, cancel, past events, directions, live counts, the full Home | The rest of the core; Home depends on it |
| 6 | Pushes and the bell | Allow notifications, pushes, reminders, RSVP nudges, the Notifications list | Polls, chat and money all send pushes |
| 7 | Find a date | Poll form, vote, pick the date, Motion 22 | Builds on Create event and on pushes |
| 8 | Crew and birthdays, finished | Member profile with Block and Report, group settings, birthdays on Crew and Home, profile photo | Chat needs Block and Report in place first |
| 9 | Event chat | The thread, mute, copy, report and delete, Motion 21 | After Block and Report |
| 10 | Money | Money tab, add expense, settle up, pay links, Motions 6 and 16 | Needs pushes; pay links are asked for here |
| 11 | You | Your profile and its edit form, settings, calendar feed, sign out, delete account | Settings needs every kind of notification to exist |
| 12 | Bring list | The switch on the form, the list, claim and undo, Motion 20 | Small, and it only needs the event page |
| 13 | Getting in, finished | Sign in with Apple, the link in the email, invite link and QR, the web invite page, Opened an invite link, Motions 1 and 2 | The last feature sprint, as you asked. Typed codes carry sign-in and invites until here |
| 14 | Dark mode | Dark values checked on every screen, set by set | Needs every light screen built |
| 15 | Release | Store listings, App Store review, and Google's closed test | The closed test's 14 days can run while other sprints are built |

Google's closed test needs 12 testers opted in for 14 days running. If fewer than 12 of your friends use Android, it needs people from outside the group.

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
