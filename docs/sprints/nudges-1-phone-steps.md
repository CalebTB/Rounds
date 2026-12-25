### Steps on real phones · Nudges piece 1

Nudges piece 1 ("Nudges") adds the host's Waiting on, Who hasn't with Nudge all, automatic nudges, and a Nudges switch in Group settings. The tests prove the rules. These steps cover what only phones show: the pushes and what they say on the lock screen, a second phone, a phone still on 1.5, the automatic run at 9 AM, and the motions.

The migrations are `20261215014500_nudges.sql` and `20261215050000_nudge_all_asks.sql`. They reached staging (`staging-dev`) with the merge into `dev`. Steps 1, 3 and 6 run on the local stack or staging. The pushes (steps 2, 4 and 5) run on staging.

Claude walked steps 1.1 to 1.4, 3.1 and 4.1 on the iPhone 17 Pro simulator on Dec 15, against a local stack, with Caleb watching (Jordan hosting "Jordan's game night", Sam as a guest); each matched the pull request. Not run there: any push (a simulator gets none, so the nudge showed in Sam's bell), a second phone, a 1.5 phone, the automatic run and the smallest phone.

**Before you start**

1. Two phones in The Usuals against staging. On one sign in as Jordan, on the other as Sam. Jordan hosts an event for later this week with Sam invited, where Sam hasn't answered.
2. Allow notifications on both phones, and lock Sam's phone before each push so you see the lock screen.
3. Check light and dark on at least one step: Settings, Appearance, Dark, then back to Automatic.

**1. Waiting on and Who hasn't (Done when 1).**
1. As Jordan, open the event. Who's coming shows "Waiting on 1" (or more) beside the faces, and the going counts sit under them.
2. Tap it: Who hasn't slides in. "Still waiting on" with the count, and only the lists that have someone: No answer yet ("Asked … ago"), Haven't paid (with the amount), Bringing nothing yet ("Nothing claimed").
3. Add a cost to the event split with Sam, and a bring list item nobody claimed. Go back and open Who hasn't again: Sam is on all three lists, and the count at the top counts Sam once.
4. As Sam, open the same event: no Waiting on, and no way to Who hasn't.

**2. Nudge all and the push (Done when 2, 3, 6).**
1. As Jordan on Who hasn't, tap "Nudge all 1". The button gives way to "Nudged today" and a tick pops on each tile, one after another. The line reads "1 person got one push. You can nudge again tomorrow." (or "4 people got one push each. …").
2. On Sam's locked phone, exactly one push arrives, naming Jordan and the event, asking about the answer, the share and the bring list together. It shows no amount.
3. Tap the push: Rounds opens on the event. Sam's bell has one row for it.
4. As Jordan, go back and reopen Who hasn't: it still reads Nudged today, with no ticks. No answer yet now reads "Asked today".
5. On Jordan's second phone (or after signing in again), open Who hasn't and try Nudge all: nothing is sent, and it says it comes back tomorrow.
6. Turn on Reduce Motion (Settings, Accessibility, Motion) on another event and tap Nudge all: the button and ticks fade, nothing pops.

**3. Automatic nudges (Done when 4).**
1. As Jordan, on Who hasn't, tap Automatic nudges. The sheet rises: "Rounds asks for you, for <event> only." Turn on Answers and Payments; Every 2 days is ticked. Close it: the row reads "On. Answers and payments, every 2 days at most." Close and reopen the screen: it still does.
2. Turn all three off: the row reads "Off. Rounds can ask for you."
3. With no connection, flip a switch: it goes back, and a toast offers Retry.

**4. The automatic push on staging (Done when 4, 6).**
1. Turn Answers on again for the event, with Sam still not answered. In the staging project's SQL editor (as the database owner), run `select public.send_auto_nudges('<today> 09:05:00 <the event's zone>');` with the date and the event's time zone. Sam's phone gets one push that names nobody: the event's countdown as its title ("<event> is in 3 days") and "You haven't answered yet. Are you going?"
2. Run it again for the same moment: nothing more is sent (the pace). Run it for two days later at 9:05: one more push.
3. Or leave it on overnight and check Sam's phone at 9 AM in the event's zone the next morning or the one after (Every 2 days).

**5. Turning nudges down, and a phone on 1.5 (Done when 5, 8).**
1. As Sam, Group settings for The Usuals: under Mute this group, turn Nudges off.
2. As Jordan, on another event Sam hasn't answered, tap Nudge all: Sam gets no push and no bell row. Jordan's screen reads Nudged today with a tick on Sam, as for anyone else.
3. An event reminder for an event Sam is going to still arrives on Sam's phone. Turn Nudges back on.
4. On a phone still on 1.5 against staging, signed in as someone who hasn't answered one of Jordan's events: Jordan's Nudge all gives it today's "nudged you to reply" push, which opens the event. If that person has answered but still owes a share or brings nothing, Nudge all gives that phone nothing.

**6. Fit (Done when 9).**
1. On the smallest phone, at the largest text size, open the event as host, Who hasn't (before and after Nudge all), the Automatic nudges sheet and Group settings: everything grows and scrolls, and Waiting on, Nudge all and every switch stay reachable.
