### Steps on real phones · Notifications piece 1

Notifications piece 1 ("What always gets through") lets a mention, and a new time, place or cancel of a plan you said Going or Maybe to, get past every Rounds mute and the Chat messages switch, with a 10-minute limit on mentions that break through. The tests prove the rules. These steps cover what only phones show: the pushes arriving, on two phones.

The migration is `20261216070000_always_pushes.sql`; it and `send-push` reached staging (`staging-dev`) with the merge into `dev`. Every step runs on staging: a simulator gets no pushes.

**Before you start**

1. Two phones in The Usuals against staging, on a build of `dev` (1.6.0 or later, so crew chat pushes reach them). On phone A sign in as Jordan, on phone B as Sam. Sam hosts an event for later this week, Friendsgiving.
2. Allow notifications on both phones. Lock phone A before each push so you see the lock screen.
3. Phone B also needs a one-off that Jordan has joined from the app as a guest (Sam hosts it; Jordan claims the link).

**1. A mention through a muted group (Done when 1).**

1. On A, Your groups, The Usuals, Group settings: Mute this group on. Its line reads "From The Usuals, only mentions and changes to plans you’re going to. It all shows in the bell."
2. On B, in Friendsgiving's chat, send "@Jordan plates?" picking Jordan from the list. A gets a push titled Friendsgiving: "Sam mentioned you: …" with the message.
3. On B, in The Usuals' crew chat, send "@Jordan lake?". A gets a push titled The Usuals.
4. On B, send a plain message in either chat. A gets no push; A's bell counts it.

**2. Through a muted one-off (Done when 2).**

1. On A, open the one-off, Your profile: Mute this one-off on. Its line reads "Only mentions, and changes if you’re going. It all shows in the bell."
2. On B, in the one-off's chat, send "@Jordan dice?". A gets the push.

**3. Chat messages switched off (Done when 3).**

1. On A, unmute The Usuals. In Settings, switch Chat messages off.
2. On B, in Friendsgiving's chat, mention Jordan. A gets the push. A plain message gets none.
3. On A, switch Chat messages back on, and mute only Friendsgiving's chat (Mute this chat). A mention from B still pushes.

**4. The limit (Done when 4).** Keep A's Friendsgiving chat muted from step 3.

1. On B, mention Jordan in Friendsgiving's chat twice within a minute. A gets one push. A's bell row for the chat counts both messages.
2. Wait 10 minutes from the second mention. Mention Jordan again: a push.
3. On A, unmute the chat. On B, mention Jordan twice in a row: two pushes.

**5. A change and a cancel through a mute (Done when 5).**

1. On A, answer Going to Friendsgiving, then mute The Usuals.
2. On B, change Friendsgiving's time. A gets the push. Change the place: a push.
3. On B, cancel Friendsgiving. A gets the push.
4. On the one-off from step 2 (still muted on A), with A Going, have B change its time: a push.

**6. Can't or no answer through a mute (Done when 6).** Make a second event, Brunch, with The Usuals still muted on A.

1. On A, answer Can't. On B, change Brunch's time. A gets no push; A's bell has "Sam changed Brunch."
2. Unmute The Usuals on A. Change Brunch's time again: A gets the push.

**7. Nothing else gets through (Done when 7).** With The Usuals muted on A, from B: make a new event, react to A's message, add a cost A shares, nudge A, and send a plain chat message. A gets no push for any of them; each is in A's bell (the reaction isn't: it is a push only).

**8. What still wins (Done when 8).**

1. On A, block Sam (Sam's profile, Block). On B, mention Jordan: no push, and nothing tells Sam. Unblock.
2. On a phone still on 1.5 signed in as Jordan, a mention in the crew chat through a mute brings no push there; the 1.6 phone gets it.

**9. The words (Done when 9).** On the smallest phone you have, with Settings, Display & Brightness (or Accessibility), Text Size at its largest: both Mute lines read whole, no word broken, the switch whole. Check light and dark.
