### Steps on real phones

Sprint 16.6 is Ready for 1.5:
- the Secret Santa question under the RSVP, the Secret Santa card above Who's coming, and a shorter Who's coming (Caleb's Dec 8 change);
- coming back to the app after a long time away;
- the dark pass for groups, circles and the question;
- the push icon;
- the bring list as rows, with Add pinned above the tabs (Caleb's Dec 8 changes, decisions 12 to 16);
- the Crew tab's compact birthday tiles (decision 17).

Every step is for the iPhone against the local stack, except step 5, which needs pushes. Nothing in 16.6 changes the database.

The tests already prove what a fake phone can, with no phone:
- **The question:** asked after Going, Maybe and Can't go and not before; I'm in and Not this year and the check on the pick; who sees the card; the draw; a failed save; an answer after the draw; the headline on one line at 320 wide; the largest text; and Reduce Motion. They are in `test/features/event/santa_question_test.dart`.
- **The Secret Santa screen without "Are you in?",** and a Secret Santa nudge opening the event page: `test/features/santa/` and `test/core/navigation/push_taps_test.dart`.
- **Coming back:** after 3 seconds, 10 minutes, 29:59, 30 minutes and 2 hours, an open sheet, and a push tap while away, all on the app clock. They are in `test/core/navigation/long_away_test.dart`.
- **Contrast:** every new tint and member colour in both themes, in `test/theme/token_contrast_test.dart`.
- **The bring list:** rows and their looks, the small Claim and Undo, a claim's rise and pop with no jump, the event card's four and "N more", Add at the bottom of an empty list and above the tabs, a new thing growing in under the rest, the list following it at its end, Add giving way and scrolling into view at the largest text on the smallest phone, and Reduce Motion. They are in `test/features/bring/` and `test/core/widgets/pinned_action_body_test.dart`.

The steps below prove what only a phone can.

**Before you start**

1. Run `supabase db reset --local`, then `scripts/seed_cases.sh --check`. Expect it to pass. Then run `scripts/seed_cases.sh`.
   - The check loads the cases itself, so it needs a fresh reset. Run after the cases are loaded, it fails with "people already exist".
2. Run the app on the iPhone against the local stack, with the phone and the Mac on the same Wi-Fi.
3. The cases give The Usuals "Holiday swap", Sam's event 17 days out, with Secret Santa on, no gift limit and nobody answered yet. Before step 1, as Sam, open its Secret Santa and set a $25 limit, so the line shows it.

**1. Any RSVP asks the question, with its headline on one line.**
1. As Jordan, open Holiday swap. (On a re-run, use any test person in The Usuals who hasn't answered its Secret Santa.) Expect no Secret Santa card and no question yet.
2. Expect Who's coming to be compact: the faces or counts close under its heading. Tap anywhere on it. Expect the guest list. Go back.
3. Tap Maybe. Expect "Join Secret Santa?" inside the RSVP card, under the three answers. Under it: "Open to everyone, coming or not. $25 limit · N in", then I'm in and Not this year on one track, nothing picked.
4. Expect the headline on one line. For the smallest phone, run it on an iPhone SE or the SE simulator at the default text size.
5. Settings › Accessibility › Display & Text Size › Larger Text, at the largest size. Expect the headline to wrap and nothing to be cut off or overlap. Put the size back.

**2. I'm in, and Not this year.**
1. From step 1, tap I'm in. Expect a check before I'm in, the question staying, and the Secret Santa card arriving above Who's coming saying You're in, with the count one higher.
2. Tap the card. Expect who's in so far and your wish list, and no "Are you in?". Go back.
3. Tap Can't go, then Going. Expect the question to stay, still on I'm in. Expect "Bringing anyone?" with Going only.
4. Tap Not this year. Expect the check to move and the Secret Santa card to fold away.

**3. The host, and after the draw.**
1. As Sam, the host, open Holiday swap before answering anything. Expect the Secret Santa card, saying "Are you in?", above Who's coming.
2. Settings › Accessibility › Motion › Reduce Motion on. On a fresh person, tap Going. Expect the question to fade in quickly, with no sliding. Turn Reduce Motion off.
3. Last, since it can't be undone: with at least three in, draw names from the card's screen as Sam. Back on the event page, expect no question, and the card saying names are drawn. As someone who wasn't in, expect no card. Step 6's dark walk of the question needs a fresh reset after this.

**4. Coming back to the app.** Run this on the phone itself. A simulator can't be left long enough.
1. Open Crew, then open the Climbers circle. Swipe home and come back within a few seconds. Expect Climbers, as it was.
2. Leave it again for about 10 minutes. Come back. Expect Climbers, as it was, after the quick load-in.
3. Leave it for more than 30 minutes. Lock the phone if you like, but don't force-quit. Come back. Expect Home in The Usuals. Tap Crew. Expect the Crew list, not Climbers.
4. Open any sheet, such as New event, and leave the app for more than 30 minutes. Come back. Expect Home, with the sheet gone.
5. Leave the app for more than 30 minutes, then open it by tapping a push, such as a chat message from a second phone. Expect the push's screen, not Home.

**5. The push icon.** This step is against staging or live, wherever pushes reach the phone.
1. On the iPhone's home screen, look for a second "Rounds" app with Flutter's blue logo. That is Sprint 0's `com.example.rounds` build. Delete it: hold it, Remove App, Delete App.
2. Restart the phone. Delete Rounds, then install it fresh from the Release build or TestFlight. Sign in and allow notifications.
3. From a second phone, send a chat message on an event this person can see. Expect the push with the Rounds icon.
4. From the second phone, answer an event this person made. Expect the RSVP push with the Rounds icon.
5. If a push still shows Flutter's logo, note which kind, and check the icon in the built app (`Runner.app/AppIcon*.png`) before anything else.

**6. The dark walk.** Settings › Display & Brightness › Dark. Compare each screen with its dark board on the V2 · Dark page.
1. **Groups, set 1:**
   - Home's group switcher, and the switch;
   - Your groups;
   - a group over it;
   - Manage group, with Mute;
   - Start a group, Join a group and Invite to group.
2. **Circles, set 8:**
   - Crew with Circles;
   - a circle;
   - New circle and Edit circle;
   - Who's it for;
   - New event for a circle.
3. **The question,** with step 1 in dark.
4. **What to expect:** each looks like its board. No text is hard to read, and no white or light-grey ground shows where the board is dark.

**7. The bring list.** As Jordan, the host, in light.
1. Make a new event, then open its bring list. Expect the empty state and its line, and Add at the very bottom, right above the tabs.
2. Tap Add. Expect the field to open in place, above the keyboard, with nothing jumping up. Add "Chips". Expect Chips to grow in under the title with a mint flash, the empty state to fold away, and the field to stay where it is.
3. Add six or seven more, until the list runs under the field. Expect each new one to land in sight, just above the field. Scroll up and add one more. Expect the list to stay where you scrolled it.
4. Tap away. Expect the field to crossfade back to Add, with no jump.
5. Tap Claim on one thing. Expect Claim to sink away and your face, "You" and Undo to rise in, with no blur and the row the same height. Tap Undo. Expect the reverse. Expect Claim and Undo to look small next to the thing's name.
6. Go back to the event page. Expect the Bring list card to show the first four, then how many more. Tap Claim there too.
7. Settings › Accessibility › Display & Text Size › Larger Text, at the largest size, on the smallest phone you have. Open the bring list and tap Add. Expect the field in sight, under the list, and nothing cut off. Put the size back.
8. Reduce Motion on. Add one more. Expect it to fade in quickly, with no flash and no sliding. Turn Reduce Motion off.

**8. The Crew tab's birthdays.** In light, then dark.
1. Open Crew. Expect three birthday tiles across: each with the date and a small face on its top line, then the name and "in N days". Expect the next birthday's tile yellow with no edge, and the others white with a thin edge, as `MvpCrew` and its dark twin draw them.
2. Tap a friend's tile. Expect their profile. Your own tile doesn't open anything.
3. At the largest text size, expect the tiles one per row, with nothing cut off.
