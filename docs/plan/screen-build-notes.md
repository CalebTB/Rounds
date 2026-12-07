# Rounds MVP screen plan and build notes

> Mirror of the claude.ai doc "Rounds MVP Screen Plan" (revision 162, copied Dec 6, 2026).
> The doc is the source. Don't edit this file by hand: when the doc changes, replace this file with a fresh copy.
>
> Board names here are the canvas names. `design/INDEX.md` maps each screen to its file in this repo.

Nov 26, 2026 · @Caleb

The MVP is 35 screens in nine sets, in the build order of the [v1 Feature Spec](https://claude.ai/artifact/6yPRxnjpgAhYJivDpafEQf). 25 start from a design already on the [design canvas](https://claude.ai/artifact/PcCUUX7VV5AyqSTn5pH5Vr) and 10 are new. We take one set at a time: you give the direction for each screen, and I draw the final version on a new MVP page of the canvas.

## How each screen goes

Every screen takes the same five steps, so nothing gets drawn before you've said where it should go.

1. **I show where it stands.** The existing board if there is one, what the v1 spec needs that it's missing, and the choices that are still open.
2. **You give the direction.** Layout, what stays, what goes, anything you want different.
3. **I draw the final screen** on the MVP page of the canvas, tappable, with its states: first-time empty, loading, error or offline, and long content. Where roles differ it gets both versions, such as host and guest, or owner and member.
4. **I check it against your build rules.** It uses only the shared colors, type and spacing. Nothing depends on a fixed width or height, and it holds on a small and a large phone. Its motion is already in the [Motion Spec](https://claude.ai/artifact/XJUjWBnuC9wgA9K6TBRXdH).
5. **You approve it.** Its status here changes to Final, and I add short build notes for that feature's sprint.

Screens are drawn once, at iPhone size and iOS-like. Where Android should behave differently (the back button, screen transitions), the screen gets a note instead of a second design.

## Decide first

Four choices change which screens exist, so they come before set 1.

- [x] **Sign-in method.** The v1 spec says email link to start, which is free. The canvas shows phone number and code, which needs a paid SMS provider. Also: does "Continue with Apple" stay on Welcome?

  Decided Nov 26: sign in by email or with Apple. One email carries both a link and a 6-digit code, so either works. Phone-number sign-in is parked. A QR code and a texted link are for invites, not sign-in.
- [x] **One group.** The v1 spec says one group. That makes Home 1 the home screen and parks the multi-group boards.

  Decided Nov 26: one group. Home 1 is the home screen and the multi-group boards are parked.
- [x] **Stretch features.** Bring list and Secret Santa: in the MVP, or straight after it?

  Decided Nov 26: both Bring list and Secret Santa are in the MVP.
- [x] **Dark mode.** Light only at launch, or both? Both means every screen is drawn and checked twice.

  Decided Nov 26: both. Every screen is designed in light first; dark mode follows as its own pass once the light screens are final.

## 0. Foundations

Approved Nov 26: [Rounds design system](https://claude.ai/artifact/7iTmrvi4ZNDkAao2XAjtUq).

Done once, before set 1, so no screen invents its own values.

- [x] **Tokens:** every color, text style, spacing step, corner radius and shadow, named once
- [x] **Components:** top bar, tab bar, buttons, list row, card, date tile, avatar, chips, segmented control, text field, sheet, toast
- [x] **States:** one pattern each for loading, empty, error and offline

## 1. Getting in

Ten screens, covering login, profiles and joining the group. The spec's bar applies to this whole set: a friend joins from a link and replies to an event in under a minute.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Launch | Motion 1, Motion 25 and Motion 26 | Changed Dec 5: the mark spins while the app loads, then connects. Motion 25 replaces Motion 2. Motion 26 is the quick load-in on coming back | Final |
| Welcome | Onboarding 1 | Three buttons: Continue with email, Continue with Apple, Log in | Final |
| Sign in | Onboarding 2 | Email entry; invalid email and too-many-tries states | Final |
| Check your email | Onboarding 2, Motion 4 | Tap the link or type the 6-digit code from the same email; waiting, wrong code, expired, resend | Final |
| Your profile | Onboarding 3 | Name, photo, birthday with month and day required, year optional | Final |
| Pay links | Onboarding 4 | Venmo, Cash App, Zelle; can be skipped. People joining from an invite don't see it and are asked the first time money comes up | Final |
| Join or start a group | Onboarding 5 | One group: enter an invite code, or name a new group | Final |
| Opened an invite link | Alt start board | Group preview that leads straight into sign-in | Final |
| Allow notifications | New | Our own ask before the system prompt, saying what you'll get | Final |
| Web invite page | New | For a phone without the app: what Rounds is, and links to install | Final |

**Build notes for set 1** (approved Nov 26; boards are on the MVP page of the canvas)

- Sign-in has no password. One email carries both a link and a 6-digit code, and new and returning people take the same path.
- Continue with Apple must be Apple's official button in the build: its black style in light, its white style in dark, and always its white style on Welcome. Apple allows only its own approved colours, so never the plum button. The boards show a text stand-in.
- Check your email moves on by itself when the sixth digit is typed or the link opens the app. Resend unlocks after the countdown.
- Your profile: first name and birthday month and day are required. Photo and year are optional.
- Photos, the camera and files always open the phone's own picker screens. No custom picker, camera or cropper; the photo is centre-cropped into the circle.
- People who join from an invite skip Pay links and Join or start a group. They are asked for pay links the first time money comes up. Their profile screen has no step dots, because it is their only step.
- Allow notifications: "Not now" must not trigger the system prompt, so the app can ask again later.
- The web invite page shows the store button for the visitor's phone first and keeps the invite code on screen.
- Loading, offline and failed actions follow the Foundations states; they are not drawn per screen.

## 2. Home

Two screens. The spec calls Home the one screen that decides whether the app feels useful.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Home | Home 1 | Next 3 events, next birthday countdown, balances with Pay and Nudge; the gift pool comes off. States: offline, loading, couldn't load | Final |
| Home, new group | New | Two steps in order: invite friends, then start an event. Drawn for just you, and for friends in with no plans yet | Final |

**Build notes for set 2** (approved Nov 26)

- Home is a scrolling screen: Up next, the next events and the next birthday under Coming up, then Balances. The large title scrolls with the content.
- An event waiting on your answer shows the three RSVP choices in its card. Answering saves at once and turns into a chip; tapping the chip reopens the choices.
- Up next is always the soonest event. The date tile shows the weekday inside seven days and the month after that.
- The birthday row is a reminder with a countdown and no button.
- Offline: a one-line banner under the top bar; Pay and Nudge are disabled; RSVPs still work and send later.
- First load shows the skeleton; a failed first load shows the error state with Try again.
- A new group shows two steps in order: Invite friends, then Start an event. When the first friend joins, step 1 is ticked and Start an event becomes the main action. The steps leave once the first event exists.
- The tab bar is on every tab root, and all four tabs are wired.

## 3. Events and RSVP

Six screens, and the core of the app. Create event has the biggest open question in the plan.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Events tab | Events 1 | Upcoming and past; a label for cancelled events; no type filters | Final |
| Event detail | Event detail · Overview | Add the +1 count, host actions and a cancelled state; the address opens in Apple Maps, Google Maps or Waze | Final |
| Guest list | New | Going, maybe, can't go, no reply yet | Final |
| Create event | Create 1 to 4 | One form instead of four steps; Where takes a place name and an address; Repeats is a grid of six tiles, two per row, ending in Custom; no type picker, card color, review step or drafts | Final |
| Edit and cancel | New | Edit form; cancel says everyone who replied will be told | Final |
| Past event | Events 2 | Recap and the chat-cleared note | Final |

**Build notes for set 3** (approved Nov 26)

- Create event is one form: name, date, time, repeats, where, note, then switches for Bring list and Secret Santa. It needs a name and a day to send, and it goes to everyone in the group.
- Where holds a place name and a typed address, edited in a short sheet. Set the address field's autofill hint so the keyboard offers saved addresses.
- On event detail, tapping the address or Directions opens the phone's standard chooser with the maps apps installed (Apple Maps, Google Maps, Waze) plus Copy address. On Android the system chooser appears. No address means nothing to tap.
- Repeats is a grid of six tiles, two per row: Never, Every week, Every 2 weeks, Every month, Every year, Custom. Each tile's second line is worked out from the event's day. Custom shows a Days / Weeks / Months switch with an "Every" stepper under it. The next event is created after each one ends.
- Date, time and sharing open the phone's own pickers and share sheet.
- RSVP: nothing is picked until you answer; answering saves at once. Going reveals "Bringing anyone?", from 0 to 5 guests.
- Guest list order: No reply yet, Going, Maybe, Can't go. Only the host sees Nudge.
- Host actions sit in the More menu: Edit event, Copy invite link, Add to calendar, Cancel event. Edit is the create form prefilled, and saving tells everyone who replied. The choices in this sheet are a tight stack of outlined tiles, not rows split by lines; a member's More menu and Which event? on Add expense use the same stack. The Sheet component in the design system has the details.
- Cancel asks first, says the chat and bring list go too, and tells everyone invited. A cancelled event stays in the list, struck through, with a Cancelled chip.
- Events tab: Upcoming and Past. An invite waiting on you shows a Reply chip and opens the event; answering in place is on Home only.
- Past event keeps who came and the costs. The chat is cleared 7 days after the event. "Do it again" opens the create form filled in from the old event.
- Create and Edit hide the tab bar; event detail, guest list and past event keep it.

* Times (decided Nov 26): every time shows in the phone's own time zone, on events, poll days, reminders and pushes. An event made for 8 PM Central reads 9 PM for a friend on Eastern time, and its date tile follows that phone's date. An event with a day and no time shows the same date to everyone. Birthdays are a month and a day with no time zone.

## 4. Find a date

Three screens, all new. This feature is in the v1 spec but nothing has been drawn for it yet.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Start a poll | New | The plus button asks first: Set a date, or Poll the group. The poll form takes a name, 2 to 5 days, one time, where and a note | Final |
| Vote | New | A list of the days with Can or Can't on each; the people-by-days grid is a second screen, Everyone's answers | Final |
| Pick the date | New | Host sees the totals and picks, with a confirmation; the poll becomes the event and everyone who could make it is marked Going | Final |

**Build notes for set 4** (approved Nov 26)

- The plus button opens a sheet with two choices. Set a date opens the create form. Poll the group opens the poll form.
- The poll form takes a name, 2 to 5 days, one time for every day, where and a note. Send stays off until there is a name and at least 2 days. The poll goes to everyone in the group.
- A poll offers 5 days at most. The limit is one shared value, checked in the app and again on the server.
- Days to offer is a strip of date tiles. The Add tile opens the phone's date picker and disappears at 5 days. Each tile has a remove badge.
- Until the host picks, the event shows a "Picking a day" chip and "Day not set yet" where the date goes.
- Vote: one row per day with Can and Can't. Nothing is picked until you answer. Each tap saves at once and can be changed until the host picks.
- Everyone's answers is a grid: people down the side, days across the top, and a "Can make it" total under it. The day with the most is tinted.
- In that grid a day column is one date tile wide. It narrows only as far as needed to keep the name column two date tiles wide, so 5 days fit with no sideways scrolling. Work the width out from the space available; long names are cut with "…".
- The host sees the days ranked by how many can make it, with Pick on each, and can pick at any time. Friends who haven't answered are listed with Nudge.
- Pick asks first. On confirm the poll becomes a normal event on that day: friends who said they can are marked Going, everyone else is asked to reply, and everyone is told the day.
- The poll form hides the tab bar; the vote, answers and host screens keep it.

## 5. Event chat

One screen. The chosen event page has a Chat tile but no chat screen behind it yet.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Event chat | Event detail 3 (chat-first), Motion 12 | One flat thread, text only, no replies or reactions; "Chat clears 7 days after the event" shown at the top; a mute bell; tap a message for a small bubble with Copy, plus Report on a friend's message or Delete on your own | Final |

**Build notes for set 5** (approved Nov 26)

- Chat is its own screen, opened from the Chat card on the event page. The tab bar is hidden and the message box sits at the bottom, above the keyboard.
- One flat thread per event, text only. No photos, replies, reactions, read receipts or typing dots. Everyone in the group can read and post, whatever their RSVP.
- Friends' messages sit on the left with avatar, name and time; yours sit on the right. Days are separated, and a "New" line marks where unread messages start.
- Small grey system lines appear for plan changes only: time or place changed, event cancelled, date picked from a poll.
- A notice under the top bar says "Chat clears 7 days after the event". After the event it counts down and the chat stays open. The server deletes the messages at 7 days.
- The bell in the top bar mutes pushes for this event's chat. While muted, a "Muted" pill sits beside the notice. The switch for all chats is in Settings.
- Tapping a message opens a small bubble just above it: Copy, plus Report on a friend's message or Delete on your own. Build it with Flutter's built-in context menu so it takes each phone's own look.
- Delete asks first, then removes the message for everyone.
- Report asks first. The message is then hidden for the person who reported it and reads "You reported this message"; the sender isn't told.
- Reports go to a list the Rounds team checks, with a way to remove a message or a member. Apple requires report, block and a contact address for any app with chat. Block is on the member profile in set 6.
- Offline shows the one-line banner. A message typed offline reads "Waiting to send" and goes out when the phone is back online. A send that fails reads "Not sent. Tap to retry."
- With no messages the screen shows the empty state. Send stays off until something is typed.

## 6. Crew and birthdays

Four screens. Birthdays come from profiles, so they live on the Crew tab and on Home, with no screen of their own.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Crew tab | Crew 1 | Group card with Invite, the next three birthdays, then every member with their birthday; a just-you state | Final |
| Member profile | Crew 2 | Birthday, pay links, what you owe each other; Block and Report in the More menu; no age or birth year shown | Final |
| Invite to group | Crew 3 | Link, code and QR, plus a button to text the link from your own phone; no join approval, any member can invite, and "Make a new link" kills the old one | Final |
| Manage group | New | Owner: rename, set a group photo, remove a member, transfer ownership (required before leaving). Member: see the owner, leave the group | Final |

**Build notes for set 6** (approved Nov 26)

- Crew tab: the group card (photo or letter tile, name, member count, Invite), the next three birthdays with countdowns, then every member with their birthday. You come first, then everyone by name. The owner is tagged.
- Birthdays have no screen of their own; they come from profiles. A birth year or age is never shown to other people.
- Tapping a member opens their profile: birthday with weekday and countdown, pay links, and the balance between you two with Pay or Nudge. Venmo and Cash App open the app; Zelle copies. A member with no pay links says so.
- The profile's More menu has Block and Report. Blocking hides that person's chat messages from you and they aren't told. You both stay in the group. Unblock sits in a banner on their profile.
- Invite friends shows a QR, a code and a link, good for 7 days, with Copy on the code and the link. Text it opens Messages with the link typed. Share opens the share sheet. The build draws the QR from the link.
- "Make a new link" asks first, then the old QR, code and link stop working. There is no join approval, and any member can invite.
- Group settings is one screen with different rows for owner and member. The owner can rename the group, set its photo, remove a member and transfer ownership, and must transfer before leaving. A member sees who owns the group and can leave.
- Group photo: optional, owner only. Tapping it opens the phone's own action sheet and photo picker. It is centre-cropped into the rounded square, and the letter tile stands in until there is one. It shows everywhere the tile does.
- Remove and Leave both ask first. The person loses the group's events and chats right away and can come back with a new invite. What they owe or are owed stays on the books until it's settled.
- Transfer ownership: pick a member, and the button names them. You stay in the group as a member.
- The Crew tab is live in the tab bar, and the screens pushed from it keep the tab bar.

## 7. Money

Three screens, all with a design to start from.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Money tab | Money 1 | What you owe and are owed, then activity, on one scrolling screen; all-square and no-costs-yet states | Final |
| Add expense | Money 3, Motion 16 | Attached to an event; whoever adds it paid; split evenly between the members going, anyone can be left out, guests not counted; asks for your pay links the first time; an expense screen shows who has paid | Final |
| Settle up | Money 2, Motion 6 | Venmo and Cash App open with the amount; Zelle copies; either side marks it paid, with Undo; Nudge once a day on what you're owed | Final |

**Build notes for set 7** (approved Nov 26)

- Rounds never moves money. Pay opens the other person's Venmo or Cash App with the person and amount filled in. Zelle has no link like that, so it copies the handle.
- An expense belongs to one event, and whoever adds it is the one who paid. It is split evenly between the members who are going. Anyone can be left out, and guests are not counted. Round to cents; a leftover cent stays with the payer.
- The Money tab is one scrolling screen: the two totals, You owe, Owed to you, then Activity. It has an all-square state and a no-costs-yet state.
- Nothing is netted across people or events, and there are no part payments. What you owe a person is the sum of your unpaid shares to them, and paying clears all of them.
- Settle up shows the amount, what it is for, the other person's pay links and Mark as paid. Either side can mark it paid, the other gets a push, and Undo is there for mistakes.
- If the other person has no pay links, one line says so in place of the three rows. Mark as paid still works.
- Owed to you has Nudge and Mark as paid. A nudge is one reminder, once a day at most.
- Add expense is a form with the tab bar hidden: amount, what it was for, the event, and who is in. It needs the first three to send. Opened from an event, the event is already filled in.
- The first time someone adds an expense with no pay links saved, a sheet asks for them. It can be skipped.
- The expense screen lists who is in and who has paid. It opens from the Costs card on the event and from Activity. Only the payer can change or delete an expense, and only until someone pays their share.
- An event with unpaid shares can't be deleted.
- The Money tab is live in the tab bar. Pay and Nudge on Home and on a member's profile open these screens, and both are off while offline.

## 8. You

Four screens, covering reminders, the calendar feed and account basics.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Notifications | Notifications · Inbox | Opened from the bell on Home; New and Earlier; a button on rows that need you; opening it clears the dot; an empty state | Final |
| Your profile | You · Your profile | Opened from your initial on Home; birthday, pay links, your group and Settings; an Edit form for photo, name, birthday and pay links | Final |
| Settings | You · Settings | Four notification toggles (event reminders, RSVP nudges, chat messages, balance reminders), reminder timing (1 week, 1 day, 2 hours), calendar feed, help, sign out, delete account; a banner when pushes are off on the phone | Final |
| Calendar feed | New | Copy your private link; add it to Apple or Google Calendar; a switch for friends' birthdays; "Make a new link" kills the old one | Final |

**Build notes for set 8** (approved Nov 26)

- The bell on Home opens Notifications, split into New and Earlier. Opening it clears the red dot; there is no mark-all-read. Rows that need you carry a button (Reply, Vote, Pay), and every row opens what it is about. The list fills even when pushes are off.
- Your initial on Home opens your profile: birthday, pay links, your group, and a Settings row. Your own row on the Crew tab opens it too.
- Edit profile is a form: photo, first name, birthday month and day with an optional year, the birthday reminders switch, and pay links. The photo opens the phone's own action sheet and picker.
- Settings has four switches: event reminders, RSVP nudges, chat messages, balance reminders. All are on by default.
- Reminder times are 1 week, 1 day and 2 hours before an event, in any combination. All three are on by default.
- When pushes are off on the phone, a banner says so and "Turn on" opens the phone's Settings for Rounds. The person's choices are kept.
- There is no dark mode switch; the app follows the phone.
- Help and contact opens an email to the Rounds team. Terms and privacy are one row.
- Sign out asks first and deletes nothing.
- Delete account asks first. It removes the profile, pay links, RSVPs and chat messages, and the person leaves the group. What they owe or are owed stays on the group's books. An owner has to transfer the group first.
- Calendar feed gives each person one private link. Add to Apple Calendar opens the phone's own subscribe prompt. Add to Google Calendar opens Google's add-from-link page, and the screen says Google can take up to a day to show changes.
- The feed holds every event the person hasn't said no to, plus friends' birthdays if that switch is on. "Make a new link" asks first, and the old link stops working.

## 9. Stretch

Two screens, listed as stretch in the v1 spec. Both are confirmed for the MVP.

| Screen | Start from | For the MVP | Status |
| --- | --- | --- | --- |
| Bring list | Bring list on Event detail, Motion 11 | Host switches it on; anyone can add to the list; members claim one thing each and tap Undo to swap; shown as tiles, two per row, on its own screen behind the card on the event | Final |
| Secret Santa | Template · Secret Santa, Motion 8 | Host sets the gift limit and who can't draw whom; joining is separate from the RSVP; the server draws; tap to reveal your match; a wish list that is one note plus link tiles (the link and an optional name), which only your Santa sees | Final |

**Build notes for set 9** (approved Nov 26)

- The host switches Bring list and Secret Santa on in the create or edit form. Each then shows as a card on the event page and opens its own screen.
- Short lists are tiles, two per row, the same family as the day tiles on the poll form. Don't use rows or tags for them.
- Bring list: anyone in the group can add something, through the Add tile at the end. Friends see the open things first.
- Each friend claims one thing. To swap, tap Undo on yours, then claim another. Claims save at once.
- You can take back something you added until a friend claims it. The host can remove anything, and removing a claimed thing tells that friend.
- Secret Santa: joining is its own answer, "I'm in" or "Not this year", separate from the RSVP. It can be changed until the draw.
- The host sets the gift limit and the pairs who can't draw each other, then taps Draw names. It needs at least 3 people and asks first. After the draw nobody can join or drop out and the pairs are fixed.
- Picking people uses person tiles, two per row, plum with a tick when picked. Add a pair and Transfer ownership both use them.
- The draw runs on the server. Each phone is only ever sent its own match, and nobody, the host included, can read anyone else's. If the pairs make a draw impossible, the host is told to remove one.
- Your match is hidden until you tap it and hides again when you leave the screen. The flip is Motion 8.
- The wish list is one note plus link tiles. "Add a link" takes the link and an optional name; the tile shows the name and the site and opens the browser. A link pasted into the note moves into a tile. Nothing is fetched from the site.
- A wish list is optional, only your Santa sees it, and it can still be edited after the draw.

## 10. Dark mode pass

Dark mode ships with the MVP and is designed after the light screens are final. It is one pass, not a second design round: the color tokens get dark values and every screen is checked against them.

- [x] Dark values for every color token
- [x] Logo, loader and illustrations checked on dark grounds
- [x] Every Final screen checked in dark, set by set

**Build notes for dark mode** (colours approved Nov 26)

- There are two themes, light and dark, both generated from the design system's `tokens.json`. The app follows the phone's setting. There is no switch for it inside Rounds.
- Every dark screen is on the canvas page MVP · Dark, in the same spot as its light version on the MVP page.
- No widget names a colour value or checks whether the theme is dark. Three things keep their light values in both themes, by wrapping them in the light theme: the launch and Welcome screens, the QR code tile, and photos.
- `outline` is a 1px edge on every card, list group, plain tile, choice in a sheet, control track and friend's chat bubble. Draw it always: it is clear in light and shows in dark. Never on a coloured fill or on the small square behind an icon or a date.
- `raised` is the picked half of a segmented control, a round stepper button and the remove badge on a tile.
- Choices in a sheet are a stack of bordered tiles `space-1` apart, with `radius-md` corners on the outside of the stack and `radius-xs` where two tiles meet. A destructive choice is last, with its label and icon in `danger`.
- Status bar and Android navigation bar icons follow the theme: light icons in dark. The launch and Welcome screens always use light icons, because they sit on plum.
- The keyboard follows the theme. The phone's own pickers, share sheet and permission prompts follow the phone by themselves.
- The web invite page uses the same two sets of values, switched by the browser's light or dark preference.
- The Undo label on a toast is `on-plum`, not coral. Coral on the dark theme's plum is under 2:1.
- The logo mark is never placed on the dark theme's plum. On a dark screen or card it needs no change.
- Checked from the markup, not by eye: every piece of text and every icon against what is behind it, on all 113 screens in both themes (3,392 pairs each). None is below 4.5:1, or 3:1 for icons and large titles. The lowest in dark is 4.67:1.

## Final pass

After the last set, three checks before the designs are called done.

- [x] System screens: signed out unexpectedly, update required, no connection at launch
- [x] One click-through from an invite link to a settled balance, with no dead ends
- [x] Build notes in place for every feature sprint

**Where the final pass stands** (Nov 26)

- The three system screens are drawn in light and dark, in the row 10 · Final pass on both canvas pages. Approved Nov 26.
- The click-through runs with no dead ends. Press Play on Invite link, then tap Join The Usuals, Continue with email, Send link, the code boxes, Continue, Turn on notifications, Pay, and Mark as paid. It ends on Paid. The same taps work on the dark page.
- An invited friend's Email, Check your email and Your profile screens have their own boards in that row, because they lead somewhere different from the ones in set 1.
- Starting a group clicks through too: Welcome, email, code, profile, pay links, group name, notifications, Home.
- Every build note was read against the final boards. Three were out of date and are corrected: the Apple button's colours, the tab bar wiring, and "chat messages" in the Settings row.

**Build notes for the system screens** (approved Nov 26)

- All three take the whole screen, after the launch animation, on the same pattern as the other full-screen states: the logo at the top, a picture, a heading, one or two lines and one button. They follow the light or dark theme like every other screen.
- At launch the app checks in this order: connection, version, sign-in.
- No connection shows only when the phone is offline and has no plans saved yet, such as the first open after installing or signing in. If plans are saved, Home opens with the offline banner instead. Try again checks once more and goes on to Home when it works.
- Update required shows when this version is older than the oldest one the server still supports. The server holds that number and the app reads it at launch. The screen can't be closed, and the button opens the App Store on iPhone or Google Play on Android.
- Signed out shows when the phone can no longer prove who the person is. Sign in again opens the log-in screen. After signing in they go back to where they were, or to Home if that can't be restored.
- None of the three deletes anything. The wording on each says so.

## 11. Motion pass

Of the 35 things that move in the MVP, 21 are covered by a motion already on the Motion page, 10 need an existing motion redrawn on the final screen, 3 have nothing yet, and 1 is left to the phone. The 10 redraws come from 8 motions, because the RSVP motion also serves poll votes and the Secret Santa sign-up.

Motion numbers are the board numbers on the Motion page of the canvas. Kit tiles are named after the dot, such as Motion 11 · Switch. Redraw means the movement is right but it was drawn on an older version of the screen.

The Motion page is laid out in four parts: Foundations, Everywhere (movement that is the same on every screen), Moments in the app's order, and Not in the MVP. The motion numbers did not change. A board that is drawn and waiting on approval says "for review" in its name, and one still on an older version of its screen says "to redraw".

Where it stands on Nov 27: every motion is approved, Drawing names (Motion 24) included. The motion pass is done and nothing is left to draw.

Changed Dec 5, the launch: Motion 1 now opens with the mark spinning while the app loads, then connecting. Motion 25 · Starting up replaces Motion 2 on a cold start. Motion 26 · Quick load-in is new, for coming back after a minute or more. Motion 25 is approved, and Motion 26 is approved for now. Motion 2 stays on the canvas under "Not in the MVP, or replaced". Sprint 14 builds all three.

| Where | What moves | Covered by | Status |
| --- | --- | --- | --- |
| Everywhere | A button, card or tile being pressed | Motion 11 · Press feedback | Covered |
| Everywhere | A screen pushing in and going back | Motion 10 | Covered |
| Everywhere | A sheet rising and leaving | Motion 10 | Covered |
| Everywhere | Switching tabs; a push banner arriving | Motion 9 | Covered |
| Everywhere | Loading: the skeleton, rows rising in, the circles loader | Motion 13 · Loading skeleton, Motion 3 | Covered |
| Everywhere | Pull to refresh | Motion 13 · Pull to refresh | Covered |
| Everywhere | An empty state's drifting circles | Motion 13 · Empty state | Covered |
| Everywhere | A banner arriving and leaving: offline, pushes off, blocked | Motion 15 · Offline + back online | Covered |
| Everywhere | A switch, the Upcoming / Past switch, a text field taking focus | Motion 11 · Switch, Segmented tabs, Text field focus | Covered |
| Everywhere | A field error and its fix | Motion 15 · Field error + fix | Covered |
| Everywhere | Picking a tile: Repeats, people, reminder times | Motion 19 · Tile pick | Covered |
| Everywhere | A toast arriving and leaving | Motion 12 · Hide + undo (its toast) | Covered |
| Everywhere | Something new landing in a list or grid; something removed folding away | Motion 15 · Add to a list, Motion 12 · Hide + undo | Covered |
| Everywhere | Date, time, photo and share screens; the keyboard; the bubble on a chat message | The phone's own movement | Phone's own |
| Getting in | Launch to Welcome, to Home on a cold start, and back from the background | Motion 1, Motion 25, Motion 26 | Covered |
| Getting in | Typing the sign-in code; a wrong code | Motion 4 | Covered |
| Getting in | A photo uploading (profile, group) | Motion 15 · Photo upload | Covered |
| Getting in | Landing on Home for the first time after joining | Motion 23 · First arrival on Home | Covered |
| Home and Events | Answering an invite on the Home card or the event page, with "Bringing anyone?" | Motion 5, Motion 11 · Amount stepper | Covered |
| Home and Events | Opening an event from its card, and going back | Motion 14 | Covered |
| Home and Events | A birthday countdown reaching the day | Motion 13 · Birthday day | Covered |
| Home and Events | The bell's dot appearing and clearing | Motion 9, Motion 13 · Badge count | Covered |
| Home and Events | Nudge, on the guest list, a poll and money | Motion 12 · Nudge | Covered |
| Find a date | Voting Can or Can't | Motion 5 | Covered |
| Find a date | The host picking the day: the poll turns into the event | Motion 22 · Poll becomes the event | Covered |
| Chat | Sending a message; one arriving; waiting to send and not sent | Motion 21 · Send a message | Covered |
| Crew | The invite QR building in; a new link replacing the old one | Motion 15 · Invite QR code | Covered |
| Crew | Copy turning to Copied: invite, Zelle, calendar link | Motion 12 · Copy invite link | Covered |
| Money | Mark as paid, through Paid to All square | Motion 6 | Covered |
| Money | Add expense: typing the amount, tapping people in or out, shares updating | Motion 16 | Covered |
| Money | Totals changing | Motion 11 · Amount stepper (rolling numbers) | Covered |
| Bring list | Claiming a thing, and Undo | Motion 20 · Claim an item | Covered |
| Secret Santa | "I'm in" or "Not this year" | Motion 5 | Covered |
| Secret Santa | Drawing names | Motion 24 · Drawing names | Covered |
| Secret Santa | Revealing your match, and Hide | Motion 8 | Covered |

**To draw: 8 redraws and 3 new**

Each goes the same way as a screen: I show where it stands, you give the direction, I draw it, you approve it.

| Motion | Kind | What changes | Status |
| --- | --- | --- | --- |
| Motion 4 · Code entry | Redraw | It was drawn for a texted code and our own keypad. Now the code comes by email and is typed on the phone's keyboard, and tapping the link skips typing | Final |
| Motion 5 · RSVP pick | Redraw | The final RSVP control, where nothing is picked until you answer; the Home card turning into a chip. The same motion serves poll votes and the Secret Santa sign-up | Final |
| Motion 6 · Mark as paid | Redraw | The final Settle screen leading to Paid with Undo, and All square on the Money tab | Final |
| Motion 19 · Tile pick (was Motion 11 · Date pills) | Redraw | The date pills are gone. The same squeeze, fill and tick moves to the two-per-row tiles, person tiles and reminder times | Final |
| Motion 20 · Claim an item (was a Motion 11 tile) | Redraw | The bring list is tiles now, not rows: the tile turns mint when you claim it, and Undo gives it back | Final |
| Motion 21 · Send a message (was a Motion 12 tile) | Redraw | No typing dots in the MVP. Adds a message arriving, waiting to send, and not sent | Final |
| Motion 14 · Card to event page | Redraw | The final event card and event page | Final |
| Motion 16 · Add an expense | Redraw | It was drawn with our own keypad. Now it is a form with the phone's keyboard, and the split is tiles two per row | Final |
| Motion 22 · Poll becomes the event | New | The host picks the day and the "Picking a day" chip gives way to the date | Final |
| Motion 23 · First arrival on Home | New | Landing on Home for the first time after joining from an invite. Nothing marks it today | Final |
| Motion 24 · Drawing names | New | The host taps Draw names: everyone who is in goes round on a ring, every face turns plum, and the ring closes into your match card | Final |

**Build notes for motion**

- Every motion is built from the easing and duration tokens only: press 90, fast 200, base 450, slow 700, stagger 60 ms. Where an older board quotes another number, build it with the nearest token. Decided Nov 27.
- Text never changes size as part of a motion. Words fade or rise in at full size.
- With Reduce Motion on, anything that moves or scales becomes a fast crossfade.
- The launch spin (Motions 1, 25 and 26) turns once per loader duration, 900 ms, for as long as the app is loading. It never stops short of one full turn, and never runs past the 10 seconds the cover waits. The circles connect only once the app is ready. Decided Dec 5.
- Motion 25 opens onto Home with the tab bar sliding up and the cards rising in one by one. Opened from a push or a link, it opens onto that screen. Its board is drawn over the v2 Home with the group selector and five tabs; the MVP lands on today's Home, with its wordmark and four tabs. Decided Dec 5.
- Motion 26 plays only after a minute or more in the background, and not when a push or a link brought you back. The plum and the logo go up as the app leaves the screen, so Rounds shows as a plum logo card in the app switcher. Under a minute the plum lifts with the fast crossfade. The minute is one value in the app config. Decided Dec 5.

**On the Motion page but not in the MVP**

These stay on the canvas and are not built.

- Motion 7 · Gift pool fills, Motion 17 · Template picker and Motion 18 · Group switcher: their features are parked.
- Motion 12 · Approve a request and Vote on a gift: there is no join approval and no gift vote.
- Motion 12 · Mark all read: opening Notifications clears the dot, so there is no button.
- Motion 12 · Long-press menu: the only menu is the bubble on a chat message, and the phone draws that.
- Motion 13 · Happening now, Seen + typing and Swipe actions, and Motion 15 · Countdown: the MVP has no live-event state, read receipts, typing dots or swipe actions.
- Motion 15 · Dark mode: the app follows the phone, so there is no switch to spread from.
- Motion 2 · Launch → Home: replaced by Motion 25 on Dec 5.

## 12. Built: what changed from this plan

Version 1 is built through Sprint 15. This is what the built app does differently from the sets above, taken from the sprint notes in the repo on Dec 6, 2026. Lines marked (Caleb) are calls you made while it was being built. The rest were made while building and are yours to keep or change. Each sprint's note in `docs/sprints/` has the full list and the reason for each.

**0. Foundations**

- Every sheet has a close button, with only the scrim behind it.
- A toast stays 3 seconds, or 5 with Undo. How long something stays is behaviour, so these are not duration tokens.
- Where a component's README and a motion board disagree, the build follows the motion board.
- At the largest text sizes, what doesn't fit gives way: a one-word title shrinks to fit rather than break, and a pinned button scrolls with the content.

**1. Getting in**

- Invite codes are 6 characters, from letters and digits that can't be misread (no 0, O, 1, I or L). The boards drew 4.
- One group per person: the server refuses a second start or join.
- On iPhone the birthday is picked on one wheel, with a "No year" row.
- Share sends the link and the code together (Caleb, Dec 4).
- Join or start remembers the code of an invite link you opened (Caleb, Dec 4).
- The sign-in email has a plum header with the logo, and its button opens the app directly (Caleb, Dec 5). Opened away from the phone, the button lands on a page at roundsapp.net/auth.
- Check your email has no "Open mail app" (Caleb, Dec 5).
- The domain is roundsapp.net, and Android is on hold, so the invite page shows only "Get Rounds for iPhone" (Caleb, Dec 4).
- At launch, a version check that fails for any reason lets the app through.

**2. Home**

- Up next shows your answer as a chip, or Reply when you haven't answered. Tapping it opens the event.
- Up next shows at most three faces, with the count beside them.
- Home and Events reload when the app comes back to the front, and at midnight.
- Offline, Home shows the last plans it loaded, under the offline banner (Caleb, Dec 6).

**3. Events and RSVP**

- An event has a start time only, not a time range.
- Anyone in the group can create an event.
- After Send, the new event's page opens.
- Cancel asks before throwing away what was typed, on Create and on Edit.
- Note to guests takes several lines (Caleb, Nov 29).
- A set time can be cleared, so an event can go back to a day only. An event's day can be up to five years ahead.
- The event page has no date tile at the top.

**4. Find a date**

- The host starts as Can on every day they offer, and can change any of them until the pick (Caleb).

**6. Crew and birthdays**

- While someone is blocked, their More menu shows Report only. Unblock is in the banner.
- Group settings shows a change's progress on its own row (Caleb, Dec 1).
- A sole owner can delete their account, and the group goes with it (Caleb, Dec 5).

**8. You**

- The group card opens Group settings over Your profile, in the same tab (Caleb).
- A tab left on Your profile comes back on its root screen (Caleb, Dec 2).
- Appearance has three choices, Automatic, Light and Dark, kept on the phone (Caleb, Dec 5). No board draws it.
- An unpicked reminder time has its words in the middle (Caleb, Dec 5).
- The calendar feed's link is on roundsapp.net (Caleb, Dec 6).
- Help in Settings goes to help@roundsapp.net (Caleb, Dec 6).

**9. Stretch: Secret Santa**

- The gift limit is optional, in whole dollars.
- Anyone in the group can say "I'm in", whatever their RSVP. Anyone who hasn't answered by the draw is left out.
- Only the host draws. The host answers "Are you in?" below setup (Caleb, Nov 29).
- Switching Secret Santa off before the draw deletes everyone's answers, pairs and wish lists. After the draw it is refused.
- Someone who leaves after the draw keeps their pair. There is no redraw.
- A wish list link opens in the phone's browser (Caleb, Nov 29).

**5, 7 and the Bring list**

For Event chat, Money and the Bring list, the sprint notes record no call of yours that changes a screen. Their build decisions are in `sprint-9.md`, `sprint-10.md` and `sprint-12.md`.

**Still open**

The decisions waiting on your keep-or-change, and the open questions, are in `docs/HANDOFF.md` under Open questions. Two would change a screen: the invite code growing from 6 characters to 8, which needs the Join board redrawn with 8 boxes, and Secret Santa remembering last year's pairs, which v2's Traditions covers.

## Next: sprint order

Decided Nov 27: Secret Santa names are drawn by Friday, December 18, 2026, three weeks out. The sprint order is worked back from that date in the [Rounds Sprint Plan](https://claude.ai/artifact/WBXW9UpumZAjdXGyuWqZcV).

## Parked for later

These are on the canvas but outside the v1 spec, so they stay out of the MVP.

- Multiple groups: the groups home, the group switcher and its motion
- The template picker, and the Birthday and Trip templates
- Gift pool, chip-in and gift votes
- "Save as a tradition" on past events
- Home 2 and Home 3
- Phone-number sign-in by text code (needs a paid SMS provider)
- Other one-tap sign-ins, such as Google
