### Steps on real phones · Themes piece 1

The owner of a group with Rounds+ picks a look for it, Ocean, Forest, Sunset or Mono, and everyone in the group sees the app in it, light and dark. A group without Rounds+ has the app's own look and no Theme row. The tests prove the rules and the screens, and the close ran a pick from one person to another on a real local server. No line below has been run on a phone. These steps cover what only phones show: how the fade feels, a friend's phone following by itself, and the first frame when Rounds opens.

They come from the notes of Parts B and C and the Join. About fifteen minutes, with two phones, or one phone and a simulator.

**Before you start**

1. A build of `dev` with this close merged, on both phones, against staging. Phone 1 is Sam, who owns The Usuals. Phone 2 is Jordan, who is in it.
2. Staging's test switch is on (`docs/RELEASES.md`, "Staging, before the first test"). In the SQL editor, as a member, `select public.set_test_plus('<group id>', 'active');` gives the group Rounds+ and `'lapsed'` ends it. Start with it off.
3. A second group that Sam owns and Jordan isn't in, with Rounds+ on and the theme Sunset, for step 6. Have its invite code ready.

**1. A free group has no themes (Done when 6).**
1. On both phones, open Crew, then Group settings in The Usuals. There is no Theme row, no gap for one, and nothing says Rounds+ but its own row.

**2. Picking one (Done when 2 and 5, Motion 72).**
1. Leave Sam's Group settings open and run `'active'`. Theme opens under Group photo within a few seconds and says Original.
2. Open it. Original has the check, and each of the five rows shows its own colors.
3. Tap Ocean. The check moves and the whole app fades to blue, tab bar and all, in about half a second. Nothing moves or changes size.
4. Tap Forest, Sunset and Mono quickly, one after another. It ends on Mono with no flicker back.
5. Go back: the row says Mono. In the same list, Album has a thin line above it, like every other row.

**3. A friend's phone (Done when 4).**
1. Leave Jordan's phone open on Home. On Sam's, pick Forest. Jordan's turns green within a few seconds, without being touched.
2. In Jordan's Group settings, Theme sits under Owner, says Forest and doesn't open. The line under it says only the owner can change the photo or theme.

**4. Opening again.**
1. Close Rounds fully on both phones and open it. It opens in Forest, with no flash of the original look.

**5. Dark, and Reduce Motion (Done when 5).**
1. With the picker open, turn the phone dark. Every row and the app turn to their dark side at once.
2. In dark, look at Home, an event, the crew chat, Money and Settings: everything reads clearly.
3. Turn on Reduce Motion in the phone's Accessibility settings and tap Ocean: the colors change at once, with no fade. Turn it off again.

**6. Switching and joining groups (Motion 73).**
1. On Sam's phone, switch to the second group: the colors fade to Sunset as it arrives. Switch back: Ocean.
2. On Jordan's phone, join the second group with its code. It arrives in Sunset, and its Group settings says Sunset. **The close fixed this one:** before, it stayed in the original look until Rounds was opened again.
3. Open a one-off: the original look. Sign out: Welcome is in the original look.

**7. No connection.**
1. On Sam's phone, turn on airplane mode and tap Mono. The app turns gray, then goes back to Ocean, and a toast says "Couldn’t change the theme. Try again."
2. Turn airplane mode off and tap Forest. The toast goes and Forest stays.

**8. A few small things in a theme.**
1. In each of the four themes, mark a cost as paid or hide something that offers Undo: the line that drains along the bottom of the toast can be seen.
2. As someone whose birthday card is waiting, open it: the name under "Happy birthday," reads clearly, in light and in dark. In dark, look at it in a group with the original theme too: the name is a lighter coral than in 1.6.0.

**9. Rounds+ ends.**
1. With The Usuals in Forest, run `'lapsed'`. Within a few seconds both phones go back to the original look and the Theme row goes, with nothing said.
2. Run `'active'`: Forest comes back on both.
