### Steps on real phones · Chat pieces 4, 5 and 6

Chat piece 4 (messages that do things), piece 5 (live cards) and piece 6 (suggestions) were closed together. With them come the crew chat's + (PR 107), the host Going on every new event (PR 106) and Reduce Motion on iPhone (PR 105). The tests prove the rules. These steps cover what only phones show: two phones live, the pushes, a phone still on 1.5, the motions on a real iPhone, and fit.

The migrations are `20261215051500_chat_made_from_message.sql`, `20261215053000_chat_card_events.sql`, `20261216050000_host_going.sql` and `20261216060000_chat_made_in_crew_chat.sql`. They reached staging (`staging-dev`) with the merges into `dev`. Every step runs on staging; steps 1 to 7 also run on the local stack.

Caleb tried pieces 4 to 6 on two simulators on Dec 15 from `chat-4-6/try`, and the fixes from that run are in PR 102. A simulator gets no push, so no push was seen there.

**Before you start**

1. Two phones in The Usuals against staging, on the build from `dev`. On one sign in as Jordan, on the other as Sam. An upcoming event with its bring list on, both members, so its chat is open to both (Friendsgiving in the test people's cases).
2. Allow notifications on both, and lock the other phone before each push so you see the lock screen.
3. Check light and dark on at least one step: Settings, Appearance, Dark, then back to Automatic.

**1. The hold menu (piece 4, Done when 1).**
1. As Jordan, in the event's chat, send "I'll bring chips" and hold it: Reply, then a group with Add to bring list and Split it, then Copy, then Delete. Hold one of Sam's messages: Add to bring list only.
2. In the crew chat, hold any message: Make an event and Start a date poll.
3. Turn on airplane mode and hold a message: no plan group. Hold a grey line or a card: no plan group.

**2. Add to bring list and its line (piece 4, Done when 2, 7, 8).**
1. As Jordan, claim "Rolls" on the bring list. In the chat, hold your "I'll bring chips" and tap Add to bring list. The sheet reads "From your message", "What's needed" says Chips, and the switch reads "You're bringing rolls. Turn this on to swap." Turn it on and Add.
2. The sheet slides away, "You added **chips** to the bring list" rises in under the message, and the message glows once. On Sam's phone the line arrives like any message.
3. Tap "chips": the bring list opens with Chips claimed by Jordan and Rolls open again. It slides in over the chat, and Back returns to the chat (since Chat piece 7, `chat-7-phone-steps.md`).
4. As Sam, hold Jordan's "Can someone grab ice?" (send it first): the sheet has no switch; Add puts Ice on the list as open.
5. Hold a message, tap Add to bring list, then Cancel: nothing is added and no line appears.

**3. Split it (piece 4, Done when 3).**
1. As Jordan, send "I paid $40 for ice and drinks", hold it, tap Split it. Split the cost opens with the banner, Ice and drinks, $40.00, and "Going · N" (or "Who came · N" after the event's day).
2. Split. The cost shows on the event, the line "You split **$40 for ice and drinks** among N" sits under the message, and Sam's locked phone gets the usual new cost push.
3. As Sam, hold the same message: no Split it.

**4. An event from a crew chat message, and its card (piece 4 Done when 4, piece 5 Done when 1 and 3, PR 106).**
1. As Sam, in the crew chat send "Leftovers lunch Sunday at 1?". As Jordan, hold it, tap Make an event: New event with the banner "From Sam's message", Leftovers lunch, the coming Sunday, 1:00 PM, for The Usuals. Send.
2. Both phones show the event card under Sam's message: "Jordan made an event", the day and time, Going / Maybe / Can't go, and "1 going" (Jordan, as host). On each phone the card rises into its own room (Chat piece 7).
3. As Sam, tap Going on the card. Within a few seconds Jordan's count rolls to "2 going" and Sam's face drops in.
4. As Jordan, tap Open: the card grows into the event over the crew chat, with no tab bar. Who's coming lists Sam as Going. Change Jordan's answer to Maybe there, go Back (the page shrinks into the card): the card shows Maybe filled.
5. Hold "Same again next month?" and tap Make an event: only the name is filled in ("Pick a day", "Add a time"). Cancel: nothing made, no card.

**5. A date poll from a message (piece 4 Done when 5, piece 5 Done when 2 to 4).**
1. In the crew chat, send "Game night next week, Fri or Sat?". Hold it, tap Start a date poll: Find a date with Game night and next week's Friday and Saturday as tiles. Send.
2. Both phones show the date poll card: each day, "1 of N can", Can and Can't. As Sam, tap Can on Friday: Jordan's card ticks within a few seconds, and the event's own Find a date card agrees.
3. As Jordan (the host), pick Friday on the poll: the card crossfades into Friday's event card on both phones.

**6. The headcount's card (piece 5, Done when 5).**
1. In the crew chat, tap +, Ask who's free, and ask. As Sam, tap In. As Jordan, Make it an event and send. The event's card is the same live card, and Sam's Going works on it.

**7. A plan that's gone (piece 5, Done when 6).**
1. As Jordan, cancel the event from step 4 from its page. Go back to the crew chat: its card is dimmed, the name struck through, "Cancelled. Nothing to answer any more.", and nothing taps. On Sam's phone with the crew chat open, it dims when the chat is opened again (not at once; this is known).
2. Start another date poll from a message, then cancel the poll from its menu: its card reads "Cancelled. Nothing to vote on any more."

**8. A phone still on 1.5 (piece 4 Done when 10, piece 5 Done when 8).**
1. On a phone with Rounds 1.5 against staging, signed in as a member of the group, open the event's chat from step 2 and 3: it opens with no error, the made lines don't show, and the messages do.
2. On that phone, add a bring list item, make an event, start a date poll and add a cost the usual ways: each works.

**9. Fit (piece 4 Done when 11, piece 5 Done when 9, piece 6 Done when 7).**
1. On the smallest phone, at the largest text size: hold a message in each chat (the menu scrolls if it must), open each of the four forms from a message, a crew chat with an event card and a date poll card, a message with two chips, and the host's "haven't answered" row (the button drops under the words). Everything grows and scrolls, and every button stays reachable.
2. On the largest phone, the same at the normal text size.

**10. Chips (piece 6, Done when 1 to 4).**
1. As Jordan, in the event's chat, send "I'll bring chips": Add to bring list rises under it with an ×. Sam's phone shows the message with no chip.
2. Send "Grabbed ice and drinks, $40. I'll bring chips too": Split it, then Add to bring list. Use Add to bring list: that chip goes, Split it stays. Tap ×: Split it fades.
3. Send "Leftovers lunch Sunday at 1?" in the event's chat: no chip.
4. In the crew chat, send "Game night next week, Fri or Sat?": Start a date poll. Send "Dinner Friday? I'll bring chips, $20": only Make it an event, and the earlier chip goes. Hold that message and make the event from the hold menu: its chip goes too.
5. Close and reopen the chat: no chips.
6. **Send itself:** type and send ten or so messages of different lengths, quickly. Each goes out whole, on one tap. (On the simulator, a send once went out with half a message and sometimes needed two taps. These pieces didn't change sending; this checks it on a real keyboard.)

**11. Who hasn't answered, on the host's card (piece 6, Done when 5 and 6).**
1. As Jordan, make a new event from the crew chat's + (step 13) with at least two members who haven't answered. Its card shows the faces, "N haven't answered", "One push each. Rounds asks politely." and Nudge N. Sam's phone shows the card with no row.
2. Tap Nudge N: each person who hasn't answered gets exactly one push, asking for an answer only, and the row turns into "Nudged today · You can nudge again tomorrow."
3. Tap "N haven't answered": Who hasn't opens over the chat, its Nudge all already used today; Back returns to the chat.
4. As Sam, turn Nudges off in Group settings; make another event and Nudge: Sam gets no push, and Jordan's row reads Nudged today as for anyone.

**12. Reduce Motion on a real iPhone (PR 105; Motions 44 and 45).**
1. Turn on Settings, Accessibility, Motion, Reduce Motion. Repeat step 2.1: the line fades in, with no glow. Repeat step 10.1: the chip fades in without rising. Answer on a card: a quick crossfade. Tap Nudge: the button crossfades to the chip.
2. Open an event from Home: it fades in rather than zooming. Turn Reduce Motion off: the motions are back.

**13. The crew chat's + (PR 107).**
1. In the crew chat, tap +: Make an event, Start a date poll, Ask who's free, Poll, each with its line. In an event's chat, + offers Poll alone.
2. Make an event: New event over the chat, no banner, no tab bar; Who's it for has no "Just a guest list". Send: the event's card sits at the bottom of the chat. Sam's phone gets it too.
3. Start a date poll with two days and send: its card lands at the bottom. Vote on it.
4. Open each again and Cancel: nothing made, no card.

**14. The host is Going (PR 106).**
1. Make an event from the Events tab: its page shows you Going, not in "no reply". Change to Maybe and back: it saves both times.
2. Start a date poll: you have no answer until you pick the day, then you're Going.
