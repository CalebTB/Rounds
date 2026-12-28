### Steps on real phones · Raised limits piece 1

Raised limits piece 1 ("Rounds+ opens the limits") leaves every limit a free group has as it is, and gives a group with Rounds+ more: any emoji as a reaction, 12 choices in a chat poll, 30 wishlist links, 10 days in Find a date, and a crew chat that is kept. A free group is never told what it doesn't have. A group whose Rounds+ ended gets its old limits back, keeps what it already had, and sees two grey lines in the crew chat before old messages are deleted. The tests prove the rules on the server and in the app, and every screen has its goldens, light and dark. No line below has been run on a phone. These steps cover what only phones show: the iPhone's own emoji keyboard and Google's picker on Android, how an emoji looks (the tests' font has none), a notification arriving, Rounds+ starting and ending live, and how the motions feel.

The steps come from each part's note (`limits-1-part-a.md`, `limits-1-part-g.md`, `limits-1-part-b.md`, `limits-1-part-c.md`) and the Join's (`limits-1-join.md`), in the order that is quickest to walk. Two of them were owed from before the build: a real Android phone for the picker (Caleb, Dec 27: "An emulator now, a real phone later"), and another company's keyboard on iPhone, which the emoji test did not try.

**Before you start**

1. Two phones on a build of `dev` from Dec 27 or later (pull requests 166, 178, 187, 188 and 192 in it), against staging, in the same group. Below they are Sam and Jordan in The Usuals. One of them an iPhone. For steps 3.6 and 3.7, a real Android phone.
2. **The iPhone build is itself the first test.** The emoji keyboard's iPhone code (`ios/Runner/EmojiKeyboard.swift`) is new in this piece. It was compiled once, on the Mac mini, for the simulator at the close, and has never run on a phone. If the build fails, send me the error and stop there.
3. Staging's test switch is on (`docs/RELEASES.md`, "Staging, before the first test"). In the SQL editor, as a member, `select public.set_test_plus('<group id>', 'active');` gives the group Rounds+, `'lapsed'` ends it yesterday, and `'off'` makes it a group that never had it. **Use `'lapsed'`, not `'off'`, on a group whose old messages you want to keep:** a group that never had Rounds+ has its year-old crew messages cleared that night, as every free group does.
4. A second group that never had Rounds+ (`'off'`, or never set), for step 1.
5. For step 6, the crew chat needs messages more than a year old. Send three messages in The Usuals' crew chat that start with "old:", then run this once in the SQL editor: `update public.group_messages set created_at = created_at - interval '400 days' where group_id = '<group id>' and body like 'old:%';`
6. Do steps 2, 4 and 6 once in dark: Settings, Appearance, Dark, then back to Automatic.

**1. A free group sees nothing new (Done when 2 and 4).**
1. In the second group, as Sam, hold a message in the crew chat: six reactions, and nothing after them.
2. In an event's chat, +, Poll: add choices to six. Add a choice goes at six, and nothing says why.
3. In You, add wishlist links to ten: Add goes at ten.
4. Start Find a date and offer five days: Add goes at five.
5. The crew chat's small line at the top reads "Messages clear after a year". Nowhere in these five places is Rounds+ named.

**2. Any emoji, on iPhone (Done when 6 and 9, Motion 74).**
1. In The Usuals, with Rounds+ on, hold a friend's message in the crew chat. The row has seven spots, the last a small face with a plus.
2. Tap the seventh spot. The emoji keyboard opens, the actions go, and the message stays clear of the keyboard. Tap an emoji: it flies to the message and its badge pops. Jordan's phone shows it within a few seconds.
3. **How emoji look.** Give a pie, a red heart, a flag, a family and a thumbs-up with a skin tone, one after another. Each is one badge, centered in its pill, not cut off, in light and in dark. Tap a badge: Who reacted shows each emoji with its own filter.
4. **A letter.** Open the spot, switch the keyboard to letters and type one. "That's a letter. Tap ☺ on your keyboard for emoji." shows and nothing is sent. An emoji after that still lands.
5. **Yours, lit.** Hold the message again: your emoji sits lit in the seventh spot. Tap it: it is taken back. Give an emoji, then tap one of the six: the emoji is replaced.
6. **The emoji keyboard turned off** (Settings, General, Keyboard, Keyboards, remove Emoji). Tap the spot: the letters keyboard opens, with no extra words. Typing a letter gives the line from 2.4. Put the emoji keyboard back.
7. **Another company's keyboard, such as Gboard.** Make it the default keyboard, tap the spot, and pick an emoji from it. It lands like any other. This was never tried, in the test or since.
8. **An event's chat** in The Usuals has the seventh spot. A one-off's chat has the six.

**3. Any emoji, on Android (Done when 6).**
1. On the Android phone, in The Usuals with Rounds+ on, hold a message: seven spots.
2. Tap the seventh. Google's picker rises under the message, in the app's light or dark. Tap an emoji: it lands, and the iPhone shows it.
3. Back closes the menu.
4. Give the same five emoji as in 2.3 and look at them on both phones: an emoji given on one draws as one badge on the other.
5. A letter can't be typed here: the picker has only emoji.
6. **Smooth scrolling, on a real phone.** Scroll the picker's whole list fast, up and down, and switch its groups along the bottom. It should not stutter or tear. An emulator can't tell; this is the one open question from the emoji test.
7. Turn the phone's dark theme on and off with the picker open: it follows.

**4. Longer polls, wishlist and Find a date (Done when 5 and 9, Motion 75).**
1. As Sam, with Rounds+ on, open an event chat, +, Poll. Add choices to twelve. The title and Send poll stay put while the choices scroll, Add a choice goes at twelve, and nothing names Rounds+. Send it.
2. On the card: six choices and "and 6 more choices". Tap it: the rest open in place. Tap "Show fewer".
3. In You, add wishlist links past ten. The list folds under "Show all 11 links", opens and folds again. Carry on to thirty if you have the patience: Add goes at thirty.
4. Start Find a date and offer ten days: five to a row, Add gone at ten. Send it, vote as both people, open Everyone's answers and slide the days: the names stay put, and the days move a whole day at a time.
5. **Rounds+ starting and ending, live.** In the second group, open New poll and add six choices, so Add is gone. Leave the sheet open and run `set_test_plus('<that group's id>', 'active')`: Add a choice comes back without closing the sheet. Run `'off'`: it goes.
6. The same with the hold menu open in that group's crew chat: the seventh spot shows, then goes. An emoji given while it was on stays, and can still be taken back.

**5. The notification (Done when 8).**
1. Close Rounds on Sam's phone. From Jordan's, give an emoji to one of Sam's crew chat messages.
2. Sam gets a notification under the chat's name: the sender, "reacted", the emoji and then the message, such as "Jordan reacted 🥧: I'll bring the pie."

**6. The crew chat, kept and after Rounds+ ends (Done when 3, 5 and 7).**
1. With Rounds+ on, open The Usuals' crew chat: the small line at the top reads "Messages are kept". Scroll up: the three "old:" messages from "Before you start" are there, over a year back.
2. Turn on Airplane Mode, close Rounds fully and open it again: the crew chat still shows its messages. Turn Airplane Mode off.
3. With the crew chat open, run `set_test_plus('<group id>', 'lapsed')`. The top line changes to "Messages clear after a year". Scroll to the top: the "old:" messages are gone, and a grey line reads "Older messages are locked until Rounds+ is renewed. They're deleted on" and a day about two months off. Hold a message: six reactions, no seventh spot.
4. Tap the grey line: the chat closes and Group settings opens in the Crew tab. (The Buy screen replaces this when it is built.)
5. In the second group's crew chat: no grey line.
6. **The warning.** In the SQL editor: `update public.group_passes set expires_at = now() - interval '46 days' where group_id = '<group id>' and environment = 'test';` then `select public.clear_old_group_chats();`. In the crew chat a second grey line arrives at the bottom: "Without Rounds+, messages over a year old are deleted on" and a day two weeks off. The locked line at the top names the same day. Nobody gets a notification for it.
7. **Renewing.** With the crew chat open, run `set_test_plus('<group id>', 'active')`. The top line reads "Messages are kept", the locked line folds away, the "old:" messages come back, and the next hold has the seventh spot. The warning line stays in the chat, and still reads true.

**7. Small phones, big text, Reduce Motion (Done when 9).**
1. Set the text size to the largest, on the smallest phone you have. The hold menu's row of seven fits and each spot is easy to hit. New poll with twelve choices, the poll's card opened, Find a date with ten days, Everyone's answers at ten days and the wishlist past ten links: nothing is cut. Two things are known here: a long choice in New poll scrolls sideways in its field rather than wrapping, and the crew chat itself overflows on the very smallest phone at the very largest text, as it did before this piece.
2. Turn on Reduce Motion (iPhone: Settings, Accessibility, Motion). Give an emoji: nothing flies or pops, the emoji is given at once, and the message still moves clear of the keyboard. Open "and 6 more choices", fold the wishlist, add a day in Find a date: each changes with a quick fade and no slide.

**What to tell me afterwards**

- Anything that looked wrong, by step number.
- Whether the picker scrolled smoothly on the Android phone (3.6), and whether the other keyboard worked (2.7).
- Which of the defaults in `docs/handoff/open-questions.md`, under Raised limits piece 1, you want changed. The ones you will have seen on the way: a single emoji's badge shows no "1" (2.2), tapping your lit emoji closes the menu (2.5), date tiles on the ten-day screens show the weekday this week and the month after (4.4), the wishlist folds to nine links and Add (4.3), and the locked line closing the chat for Group settings (6.4).
