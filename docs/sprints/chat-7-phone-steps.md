### Steps on real phones · Chat piece 7

Chat piece 7 ("Smoother chat moments") is two motions: a card is there when a chat opens and a new one rises into its own room (Motion 51), and a grey line's bring item or cost slides in over the event chat, with Back returning to the chat (Motion 52). The tests prove the rules, and both parts were walked together on an iPhone 17e simulator on Dec 22, with the friends' side faked through the local server; Caleb tried the line pages there too (Dec 23). These steps cover what only phones show: two people live over the real server, the edge swipe under a thumb, and how it feels.

There is no migration and nothing to set up on the server. 1.6.0 carries it, so run these beside `chat-4-6-phone-steps.md`; where the two disagree about a grey line's page or how a card arrives, these win.

**Before you start**

1. Two phones on a build of `dev` from Dec 24 or later (PRs 136, 137 and 141 in it), against staging, in the same group. Below they are Jordan and Sam. An upcoming event with its bring list on, both members.
2. The crew chat needs two or three event cards and a date poll card. If it has none, make them from its + first; the test people's cases have none there. Then send enough messages to scroll.
3. Do steps 1 and 5 once in dark: Settings, Appearance, Dark, then back to Automatic.

**1. Cards are there when the chat opens (Done when 1, 2, 6).**
1. As Jordan, open the crew chat. Each event and date poll shows as its card, or as a grey skeleton of the card on a slow connection. No "Jordan made an event" line shows first, and nothing jumps.
2. Scroll up past the cards and back down. They are already drawn.
3. Go back and open the chat again: the same.
4. If the crew chat has a headcount that became an event, its card is there too. Turn a new headcount into an event: it still folds into the event's card (Motion 43).
5. Open an event's chat that has a grey line or two and do the same.

**2. A friend's answer, live (Done when 2). The one part no test covers.**
The piece changed when a card reads itself again, and only the real server shows whether every answer still arrives.
1. Both phones in the crew chat with the same event card in view. As Sam, tap Going. Within a few seconds Jordan's count rolls and Sam's face drops in. Change it to Maybe: Jordan's card follows.
2. As Jordan, scroll the card out of view. As Sam, change the answer. Scroll back: the card may still show the old answer. Leave the chat and open it again: it shows the new one.
3. As Jordan, open the chat, and have Sam answer in the same second or two. If Jordan's card misses it, it is right after the next answer or the next opening.
4. As Jordan, turn on airplane mode for ten seconds with the card in view, have Sam answer meanwhile, and turn it off. Jordan's card catches up by itself.
5. As Sam, vote on the date poll's card: Jordan's days tick the same way.

**3. A friend's new card (Done when 3).**
1. Jordan at the newest message. As Sam, hold a message and tap Make an event, then send. On Jordan's phone the room opens under the message, the chat glides up, and the card rises in. No grey line first.
2. Jordan scrolled further up. As Sam, make another. Nothing on Jordan's screen moves, and the pill says "1 new".

**4. A card you make (Done when 4).**
1. As Jordan, tap +, Make an event, and send. The form slides away, then the card lands.
2. Hold a message, tap Make an event, and send. The form slides away, the card lands under the message, and the message glows once.
3. Start a date poll the same way.

**5. A grey line's page over the chat (Done when 7, 8, 9).**
1. In the event's chat, add a bring item from one message (Add to bring list) and split a cost from another (Split it). Type a few words in the box and don't send them. Scroll so both grey lines show.
2. Tap the underlined item. The bring list slides in from the right over the chat, with no tab bar and "Chat" as its back. The item glows lavender once.
3. Tap Chat. You are at the same place, your words still in the box.
4. Tap the underlined cost. It slides in the same way, in one movement, and nothing glows (Caleb, Dec 22).
5. Swipe in from the left edge, slowly. The page follows your finger. Let go early once (it falls back), then go all the way: the chat is as you left it.
6. Do 2 and 3 once with the keyboard up.
7. With a bring list longer than the screen, tap a line whose item is far down. The list scrolls to it, and it glows. (The scroll starts while the page still slides in; that is known, and an open question.)

**6. From the crew chat (Done when 9).**
1. In the crew chat, tap Open on an event's card, open its chat, and tap the cost's line. Back goes to the event's chat, Back again to the event, and Back again to the crew chat at the same place.

**7. Everywhere else (Done when 10).**
1. Open the bring list and a cost from the event's page, and a cost from Money: as before, with their own back and no glow.
2. Tap a push or a bell row about a cost: it opens as before.

**8. Someone outside the event's circle (Done when 5).**
1. In a group with a circle, make an event from the crew chat for that circle only. On the phone of someone outside it, the crew chat shows a grey line with no name and no link, and no card.

**9. Reduce Motion on a real iPhone (Done when 11).**
1. Settings, Accessibility, Motion, Reduce Motion on. Make an event from the +: the card takes its room at once and fades in.
2. Tap a bring line and Back: the page crossfades in and out, with no glow.
3. Turn it off again.

**10. Fit (Done when 12).**
1. On the smallest phone at the largest text: open the crew chat with its cards, and both line pages. Everything scrolls, and every button stays reachable. A card at this size is taller than its skeleton and settles to its size; that is known.
2. On the largest phone, the same at the normal size.
3. On an Android phone, steps 3, 5 and 6 once, with the system's back gesture in place of the edge swipe.

**11. What the chat opens is up to date (PR 141).**
1. As Jordan, open the event's chat, with a bring list line in it, and stay there. As Sam, claim something on that list. As Jordan, tap the line: Sam's claim shows without pulling down.
2. As Jordan, still in the chat, have Sam answer Going. Hold your own "I paid $40 for ice and drinks" and tap Split it: Sam is among the people.
3. As Jordan, claim something on the bring list and go back to the chat. Hold your own "I'll bring chips" and tap Add to bring list: the switch is off and names what you already bring.
