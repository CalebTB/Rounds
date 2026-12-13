### Steps on real phones · Chat piece 1

Chat piece 1 adds reactions, a hold menu of Rounds' own, replies, mentions and the "new" pill to every event chat. The tests prove the logic. These steps cover what only a phone shows: the hold, the haptics, the swipe beside iOS's back swipe, two phones live, pushes and a 1.5 phone.

The migration is `20261213065918_chat_reactions_and_replies.sql`. Steps 1 to 8 run on the local stack. Step 9 needs pushes, so it runs on staging once the pull request is merged into `dev` (a merge into `dev` puts the migration on staging).

**Before you start**

1. Run `supabase db reset --local`, then `scripts/seed_cases.sh`.
2. Run the app on the iPhone against the local stack, and on a second phone or the simulator. On one sign in as Sam and on the other as Jordan ("Sign in as" list). Both open Game night's chat.
3. Check light and dark on at least one step: Settings, Appearance, Dark, then back to Automatic.

**1. The hold menu (Done when 1).**
1. As Sam, hold one of Jordan's messages. Expect a medium tap, the message lifting, the chat dimming and blurring behind, six reactions above and Reply, Copy, Report below (board V2ChatHold).
2. Hold one of your own. Expect Delete in place of Report (V2ChatHoldOwn). Tap Delete: the confirmation is the one already built.
3. Tap outside. Expect it all to fade away. Hold a grey line ("… changed the time"): nothing happens.

**2. Reacting (Done when 2, 3).**
1. Hold Jordan's message and pick Love. Expect a light tap, the menu closing and a heart badge popping onto the bubble, tinted as yours (Motion 39).
2. Hold it again and pick Wow. Expect the heart to swap to Wow, not a second badge.
3. Hold it and tap Wow again. Expect it to shrink away.
4. Double tap the message. Expect a thumbs up. Double tap again: nothing changes.

**3. Live, on two phones (Done when 4).**
1. On Jordan's phone, scroll so a message of Sam's sits mid-screen. On Sam's phone, react to it.
2. Expect the badge on Jordan's phone within a few seconds, without the chat jumping, reloading or the list moving under your finger.
3. Take it back on Sam's phone. Expect it to go on Jordan's.

**4. Who reacted (Done when 5).**
1. React to the same message from both phones. Tap its badge. Expect a sheet with each person under their reaction, you first (V2ChatWhoReacted). Tap your row: your reaction goes and the sheet updates.
2. As Sam, block Jordan (Crew, Jordan, the More menu, Block Jordan). Expect Jordan's reactions gone from Sam's badges and Who reacted, and the counts one lower.

**5. Offline (Done when 6).**
1. Turn on Airplane Mode. Hold a message. Expect the reaction row dimmed, and a tap on it does nothing. Double tap: nothing.
2. Send a message. Expect it to wait and send when you're back, as today.

**6. Replies (Done when 8).**
1. Swipe one of Jordan's messages a little to the right and let go early. Nothing happens. Swipe further: expect the reply arrow to pop in with a light tap, the message to spring back, and the reply bar over the box with Jordan's name and one line (V2ChatReplying). The keyboard comes up.
2. Check the swipe from the left edge still goes back a page, and a swipe on a message doesn't.
3. Type and send. Expect the sent message to carry a small quote (V2ChatReply). On Jordan's phone too.
4. Tap the X on a reply bar: the reply goes, the typed words stay.
5. Scroll far up, then tap a quote whose original is far above. Expect the chat to glide to it and the original to glow lavender, then "Back to newest" to take you back.
6. On Jordan's phone delete the original. Expect the quote on both phones to read "Message deleted", greyed, and a tap on it does nothing (V2ChatReplyGone).

**7. Mentions (Done when 9, first half).**
1. Type "@". Expect a list of the chat's people with their answer under each name (V2ChatMention). Type "@J": only names starting with J. Type "@Zzz": no list.
2. Pick Jordan, finish and send. Expect "@Jordan" in colour in the bubble on both phones.

**8. The pill (Done when 10).**
1. On Sam's phone scroll up a few screens. From Jordan's phone send three messages. Expect "3 new" above the box (V2ChatNewBelow). Tap it: the chat glides down and the pill goes.

**9. Pushes (Done when 7, 9), on staging after the merge.**
1. Lock Sam's phone. Jordan reacts to Sam's message. Expect one push, "Jordan liked: …", and no row in the bell. Jordan swaps the reaction: no second push. Jordan takes it back: nothing.
2. Sam mutes the chat (the bell in its top bar). Jordan reacts to another of Sam's messages: no push. Jordan sends "@Sam you there?": expect a push "Jordan mentioned you: …" even though the chat is muted.

**10. A phone on 1.5 (Done when 11).**
1. With the App Store's 1.5 on one phone and this build on the other, both in the same chat on staging: send from each, and expect each to arrive on the other. The 1.5 phone shows a reply as a plain message and no reactions, and nothing breaks.

**11. Sizes (Done when 14).**
1. On the smallest phone you have, set the largest text size (Settings, Accessibility, Display and Text Size, Larger Text). Open the hold menu, a reply bar and the @ list. Expect nothing cut off or overlapping, light and dark.
