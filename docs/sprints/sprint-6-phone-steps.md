# Sprint 6 · Steps for a real phone

For Caleb to run on real phones. Part A needs nothing beyond the app and the
Supabase project. Part B needs the Firebase project and the Apple push key,
and send-push deployed with its secrets set.

The seven test people: Sam, Jordan, Alex, Riley, Casey, Morgan, Taylor. Sam
owns The Usuals. Taylor starts in no group. Use "Sign in as" to switch.

Each line from the "Done when" list is marked with how it is proved:
**Test** (already passes in a suite), **Phone** (these steps only), or
**Both**.

## Part A. Today, without Firebase

### A1. Allow notifications, once (Done when: line 4 setup)

1. Sign in as Taylor on a phone that has never had Rounds. Walk Your profile,
   then Start a group.
2. Expect Allow notifications, in Rounds' own words, before Home. The phone's
   own prompt must not have shown yet.
3. Tap **Not now**. Expect Home, and still no phone prompt.
4. Close the app completely and open it again. Allow notifications must not
   come back.
5. Sign in as Jordan, who joined before this sprint. Expect Allow
   notifications once. Tap **Allow notifications**. Expect the phone's own
   prompt. Answer Don't Allow. Expect Home.
6. Sign out and in as Jordan again. Expect no second Allow notifications.

### A2. The bell's list fills with pushes off (Done when: line 4, Both)

1. On Jordan's phone, notifications are now off for Rounds (step A1.5). On
   Sam's phone, sign in as Sam.
2. As Sam, make an event "Game night" in The Usuals.
3. On Jordan's phone, pull Home down. Expect the bell to show its red dot,
   with no push having arrived.
4. Tap the bell. Expect "Sam invited you to Game night" under New. Back to
   Home: the dot has gone. Open the bell again: the row is under Earlier.
5. As Sam, change Game night's time. On Jordan's phone, pull down. Expect a
   new row "Sam moved Game night to ...".
6. As Sam, cancel Game night. Expect a "cancelled" row on Jordan's phone.
7. Tap a row. Expect that event's page, inside Home.

### A3. Nudge, and the 24 hour refusal (Done when: line 3, Both)

1. As Sam, make an event "Dinner" in The Usuals. Have Jordan answer, and
   leave Alex unanswered.
2. As Sam, open Dinner's guest list. Expect a Nudge on Alex's row, and none
   for Jordan, who answered.
3. Tap Nudge on Alex. Expect it to say it was sent.
4. Tap Nudge on Alex again right away. Expect it refused in plain words, with
   no second row for Alex.
5. Tap Nudge on Riley. Expect it to go: the day is per person.
6. As Alex, open the bell. Expect exactly one "Sam nudged you to reply" row.
7. As Jordan (not the host), open Dinner's guest list. Expect no Nudge.
8. On Secret Santa's host setup for a swap, as Sam: nudge someone who has not
   answered; the second tap inside a day is refused the same way.
9. Next day (24 hours later), Nudge Alex again. Expect it to go.

### A4. Moving an event's time moves its reminders (Done when: line 6, Both)

The reminders are written to the database; before Firebase they show on the
bell once due.

1. As Sam, make an event "Picnic" two days from now at 8 PM.
2. As Sam, change Picnic's time to a day later at 8 PM.
3. In the Supabase dashboard (read only), open the `reminders` table for
   Picnic. Expect each member's three rows at the new time (1 week, 1 day,
   2 hours before), none at the old.
4. Edit only Picnic's note. Expect the same row ids, not new ones.

### A5. Someone who has left gets nothing (Done when: line 5, Both)

1. The app has no Leave group yet. In the Supabase SQL editor, as the project owner, set `left_at = now()` on Morgan's row in `memberships` for The Usuals.
2. As Sam, make an event, change it, and Nudge. In the bell as Morgan,
   expect nothing new from any of them.
3. In the dashboard, Morgan has no `reminders` rows for The Usuals' events.

### A6. A phone in another zone (Done when: line 2, the list's words)

1. Make an event at 8 PM Central. Set a phone to Eastern in the phone's own
   Settings.
2. Open the bell, and the event: both read 9 PM.

## Part B. When Firebase and the Apple key exist

Do each as the person named, on that person's own phone, with Allow
notifications answered Allow. For every step, lock the phone and wait.

### B1. A reminder on a locked iPhone, and tapping it (Done when: line 1)

1. Sign in as Alex on an iPhone. Allow notifications.
2. As Sam on another phone, make an event two hours and a few minutes from
   now. Open Supabase and bring Alex's 2-hour reminder `send_at` forward
   to a minute away (dashboard, as the project owner, on a test event only).
3. Lock the iPhone. Wait for the reminder. Expect it on the lock screen,
   reading "Starts in 2 hours" with the day and time.
4. Tap it. Expect Rounds to open straight onto that event, inside Home.
5. Repeat with the app swiped away (closed), and again with the app in the
   background. Both open the event.
6. Repeat with the app open and in front. Expect the in-app banner, not a
   system notification. Tap it: the event opens.

### B2. The same on a locked Android phone (Done when: line 1)

1. Repeat B1 as Riley on an Android phone. On Android 13 and later, expect
   the phone's own permission prompt after Allow notifications.
2. Also check the notification sound and the lock screen's wording.

### B3. Eastern reads 9 PM (Done when: line 2)

1. As Casey, on a phone set to Eastern, Allow notifications. Open the app
   once so the phone registers with its zone.
2. As Sam, make an event at 8 PM Central. Bring Casey's reminder forward
   as in B1.2.
3. Lock the phone. Expect the push to read 9 PM, and the bell's row too.
4. Set Casey's phone to Central, open the app, wait for the next reminder on a
   new event: it reads 8 PM. This proves the zone moves with the phone.

### B4. A push with pushes off (Done when: line 4)

1. As Jordan, turn notifications off for Rounds in the phone's Settings.
2. As Sam, make an event. Expect no push on Jordan's phone, and the red dot
   on the bell after opening the app.

### B5. Someone who left gets no push (Done when: line 5)

1. Morgan has Allow notifications on. Mark Morgan as left, as in A5.1.
2. As Sam, make an event, then Nudge. Expect no push to Morgan's phone, and
   no new row in Morgan's bell.
3. Morgan joins again with the invite code (Join a group). Expect pushes again for events
   made from then on.

### B6. Moving the time moves the push (Done when: line 6)

1. As Sam, make an event a few hours away. Bring Alex's 2-hour reminder to a
   few minutes away, then move the event a day later.
2. Wait past the old time. Expect no push on Alex's phone.
3. Bring the new 2-hour reminder forward. Expect it, reading the new day.

### B7. Draw names and new event pushes

1. As Sam, draw the Secret Santa. Expect everyone in the swap to get "names
   are drawn", and tapping it opens the Secret Santa.
2. A new event, a changed event, a cancelled event and a nudge each push
   once to the right people. The host is never pushed about their own act.

### B8. One person, two phones

1. As Jordan, sign in on a second phone with Allow. Both phones get the
   reminder.
2. Sign out on the first phone. Only the second keeps getting pushes.
