### Steps on real phones · Chat piece 2

Chat piece 2 adds the crew chat, the headcount ("Ask who's free" and Make it an event) and polls in every chat. The tests prove the logic. These steps cover what only phones show: two phones live, pushes, a phone still on 1.5, and the motions.

The migrations are `20261213230057_crew_chat.sql`, `20261213230058_headcounts_and_chat_polls.sql` and `20261213233320_chat_2_audit_fixes.sql`. They reached staging (`staging-dev`) with the merge into `dev`. Steps 1 to 5 and 7 to 9 run on the local stack or staging. Steps 6 and 10 need pushes or a 1.5 phone, so they run on staging.

Caleb ran most of steps 1 to 5 and 7 on two simulators (Sam on the iPhone 17, Jordan on the iPhone 17e) on Dec 14, against the local stack. The pushes, a 1.5 phone, Reduce Motion and leaving the group were not run there.

**Before you start**

1. Two phones in The Usuals. On one sign in as Sam, on the other as Jordan ("Sign in as" list in a debug build, or the real accounts on staging).
2. Check light and dark on at least one step: Settings, Appearance, Dark, then back to Automatic.

**1. The crew chat card (Done when 1).**
1. On Sam's Crew tab, the Crew chat card sits under The Usuals' card, above Birthdays. With nothing sent yet it reads "Say hi to The Usuals" (board `V2CrewChatCard`).
2. Circles below show each circle tile at the same short height as New circle, its name over "3 people" (Caleb, Dec 14).

**2. Opening and sending (Done when 2).**
1. Tap the card. The crew chat opens over the tab bar: "Crew chat" centred over "The Usuals", the bell at the right, and the drifting faces (`V2CrewChatEmpty`). Turn on Reduce Motion: the faces keep still.
2. As Sam, send "Saturday works for me." On Jordan's phone, within a few seconds, the card shows "Sam: Saturday works for me.", the time and a 1.

**3. Everything an event chat does (Done when 3).**
1. On Jordan's phone, in the crew chat: react to Sam's message, swipe to reply, `@`-mention Sam, delete your own message, report one of Sam's. Each works as in an event chat.
2. On Sam's phone scroll up, and send three from Jordan: "3 new" shows.

**4. Leaving and blocking (Done when 4).**
1. As Jordan, block Sam. Sam's crew messages, reactions, answers and votes no longer show or count on Jordan's phone, in the chat or on the card. Unblock.
2. Have Jordan leave The Usuals. Jordan's Crew tab and bell no longer reach its crew chat. Rejoin: the chat reads again.

**5. The headcount (Done when 8, 9).**
1. As Sam, tap + beside the message box: Poll, then Ask who's free. Tap Ask who's free, type "Lake day Saturday?", pick a Saturday on the phone's own date screen, and tap Ask. The card unfolds at the bottom (Motion 42).
2. On Jordan's phone tap In. On Sam's phone, within a few seconds, In's bar grows, Jordan's face drops in and the count changes. On Jordan's phone tap Maybe (it moves), then Maybe again (taken back). Tap In again.
3. On Jordan's phone tap Make it an event. The form opens with the name, the day, The Usuals and "1 person said In…". Send. The form closes to the chat with a toast; the headcount folds away, and "You made Lake day Saturday? an event" and the event's card arrive (Motion 43). Jordan hosts: whoever makes it hosts (Caleb, Dec 13).
4. Tap the event card. The event opens in the Crew tab, with the tab bar; Who's coming's See all opens the guest list; Back goes to Crew.

**6. Two presses (Done when 10).**
1. Ask another headcount and answer In on both phones. Put Sam's phone in Airplane mode, open Make it an event and fill it. On Jordan's phone make it an event. Turn Airplane mode off on Sam's phone and Send: no second event appears on the Events tab, and the chat says "It's already an event."

**7. Polls (Done when 11, 12).**
1. As Sam, open Friendsgiving's chat. Tap +: Poll alone. Tap Poll, type "Which pie?", fill Pumpkin and Pecan, Add a choice, Apple, then Send poll. The card unfolds: "You asked", "Pick one".
2. On Jordan's phone tap Pumpkin: on Sam's phone the bar grows and Jordan's face drops in. Tap Apple (the vote moves), then Apple again (taken back).
3. In the crew chat, start a poll with "People can pick more than one" on: "Pick any", and two taps leave two choices filled.
4. As Sam, hold the poll from 7.1: Close is offered. Close it: "Closed. Pumpkin won." (or each choice that tied, or "Closed. No votes."), dimmed, and no more taps. No grey line is added (Caleb, Dec 13). As Jordan, hold it: Report, no Close or Delete.
5. Close a headcount the same way as its asker: it reads "Closed" and takes no answers.

**8. Reduce Motion and offline.**
1. Turn on Reduce Motion and repeat 5.2 and 7.2: answers and votes crossfade rather than grow or pop.
2. Airplane mode: the + and the cards' rows are dimmed and take no taps.

**9. Pushes and the bell (Done when 6), on staging with 1.6 builds.**
1. Lock Jordan's phone. As Sam, send in the crew chat: Jordan gets one push. Send two more: no second push, and the bell has one row, "Sam wrote in the crew chat." Tap it: the crew chat opens.
2. On Jordan's phone, mute the crew chat (its bell). The card shows the crossed bell. Send from Sam: no push, but the bell row is still there. Unmute, then mute The Usuals from Group settings: no push either.
3. Put Jordan in a second group and select it. Send from Sam in The Usuals' crew chat and tap the push on Jordan's phone: the app switches to The Usuals and opens its crew chat.
4. With Jordan's crew chat open, send from Sam: no banner. With an event chat open instead: the banner shows.
5. Sam asks who's free: Jordan's push reads "Sam asked who's free". Answering, voting and closing send nothing.

**10. A phone still on 1.5 (Done when 7), on staging.**
1. One phone with the App Store's 1.5, signed in as Sam; another with this build, as Jordan. In Friendsgiving's chat, Jordan starts a poll, reacts to it and replies to it. On the 1.5 phone the chat still opens, sends and receives, with no poll shown and no error.
2. With the 1.5 phone and a 1.6 phone signed in as the same person, have a friend write in the crew chat. Only the 1.6 phone gets the push.

**11. Sizes (Done when 14).**
1. On the smallest phone you have, at the largest text size, open the crew chat, the + menu, Ask who's free, New poll, a headcount card and a poll card. Expect nothing cut off or overlapping, light and dark.
