### Steps on real phones · Menus piece 1

Menus piece 1 ("One bordered list") changes how every menu and picker looks and nothing about what they do: the light purple boxes are gone, the choices sit in one bordered list with thin lines between them, and the side-by-side boxes are white with a thin edge until one is picked. The tests prove each row still does and says what it did, and every changed screen has its goldens, light and dark. No line below has been run on a phone. These steps cover what only a phone shows: how the new look reads at arm's length, in dark, at the largest text, and that a tap still lands.

There is no migration and nothing to set up on the server. It ships with 2.0. The steps come from each part's note (`menus-1-part-a.md`, `menus-1-part-b.md`, `menus-1-part-c.md`), in the order that is quickest to walk.

**Before you start**

1. One phone on a build of `dev` from Dec 27 or later (pull requests 180, 182 and 184 in it), against staging. Below you are Sam, in The Usuals, who owns the group and hosts an event; a second group to switch to.
2. Have ready: an event Sam hosts and one Sam was invited to, a date poll Sam started, an event where Sam owes a friend who has pay links, a birthday with a chip-in, a finished one-off Sam hosted, and a Secret Santa Sam runs. Skip a step whose thing you don't have; the look is the same list everywhere.
3. Walk steps 1 to 4 once in light and once in dark: Settings, Appearance, Dark, then back to Automatic.

**1. The ··· menus (Done when 1 and 4).**
1. Open the event you host and tap ···. The choices are one bordered list with thin lines between them and plain grey icons, with Cancel event in red at the bottom. Tap Copy invite link: it copies as before.
2. Open the event you were invited to and tap ···: the same look, with a guest's choices.
3. Open the date poll you started and tap ···: the same look.
4. Open a friend from Crew and tap ···. Block and Report each have their second line, in the same list.
5. In a group with Rounds+ (`select public.set_test_plus('<group id>', 'active');` on staging), open a photo and tap ···, then tap Add on an event's Photos page: both are the same list.

**2. The pickers (Done when 2 and 4).**
1. Tap the group name at the top. "Your groups" is one bordered list with thin lines and no purple boxes; each group keeps its colored letter. Tap another group: its row turns light purple for a moment, and the app switches.
2. New event, then Who's it for. One bordered list, the tick on the one picked. Pick a circle: the sheet closes and the row names it.
3. Money, Add expense, then Event. One bordered list, each date on a light tile, a filled circle on the one picked. Pick another: the row names it.
4. On the event where you owe a friend, tap the Costs card. The ways to pay are one bordered list with their V, C and Z. Tap one: it opens the pay app. Turn on Airplane Mode and open the sheet again: the ways don't respond. Turn it off.
5. On the birthday with a chip-in, tap Chip in: the same list.
6. As the host, on an event, Waiting on, then Automatic nudges. Two bordered lists. Flip a switch and pick another pace: each saves, and the tick moves.
7. Inside the finished one-off, Make it a round: one bordered row with a plain people icon. Tap it: New group opens.

**3. The side-by-side boxes (Done when 3 and 4).**
1. Tap "+" on Home. New event's two boxes have a thin edge and no purple, each with a small icon beside its title. Tap "Set a date".
2. Tap Repeats. Six boxes, two to a row, white with a thin edge. Tap each: it fills plum with a tick beside its title, the last one empties, and no box changes size.
3. Tap Custom. The Days, Weeks, Months switch and the Every row open below. The Every row has the same thin edge, and plus and minus still change the number and the Repeats row behind.
4. Crew, the group's settings, Transfer ownership: tap a member. Their box fills plum with a tick and a ring round their face. Close it without confirming. In the Secret Santa you run, Add a pair: tap two people the same way.
5. On an event page, "Bringing anyone?" looks as it did before.

**4. One screen with everything (Done when 6).**
1. In a group, New event, then Where. The recent places are the same bordered list, each with an × of its own (this sheet is `places-1`'s; it is here only because it is the first new sheet built on the list).

**5. The largest text (Done when 5).**
1. Set the phone's text size to the largest. Open the ··· menu on the event you host, the group menu, Which event? on Add expense, Repeats and New event. Nothing is cut off, words wrap rather than end in "…", and each sheet scrolls if it needs to.
2. On the smallest phone you have, the same at the normal size.

**6. A screen reader, once (Done when 4).**
1. With VoiceOver on, open the ··· menu on an event and swipe through it: each choice is read as a button by its name. Open Who's it for: each is read as one of a group, with "selected" on the one picked.

**7. Android.**
1. Steps 1.1, 2.1 and 3.2 once on an Android phone, when there is a 2.0 build for it.

**What to tell me if it looks off.** The defaults that wait on you are in `docs/sprints/menus-1.md`, "Decisions made along the way". The ones you can see here: words wrap where the board cuts them short (A3), Make it a round's icon has no box (B2), the Every row's plus sits a little further in than the board draws it (C2), and the tick keeps its room on every Repeats box (C3).
