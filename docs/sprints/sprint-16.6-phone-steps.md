### Steps on real phones

Sprint 16.6 is Ready for 1.5:
- the Secret Santa question after Going;
- coming back to the app after a long time away;
- the dark pass for groups, circles and the question;
- the push icon.

Every step is for the iPhone against the local stack, except step 5, which needs pushes. Nothing in 16.6 changes the database.

The tests already prove what a fake phone can, with no phone:
- **The question:** who is asked and who isn't, I'm in and Not this year, a failed save, the headline on one line at 320 wide, the largest text, and Reduce Motion. They are in `test/features/event/santa_question_test.dart`.
- **Coming back:** after 3 seconds, 10 minutes, 29:59, 30 minutes and 2 hours, an open sheet, and a push tap while away, all on the app clock. They are in `test/core/navigation/long_away_test.dart`.
- **Contrast:** every new tint and member colour in both themes, in `test/theme/token_contrast_test.dart`.

The steps below prove what only a phone can.

**Before you start**

1. Run `supabase db reset --local`, then `scripts/seed_cases.sh --check`. Expect it to pass. Then run `scripts/seed_cases.sh`.
   - The check loads the cases itself, so it needs a fresh reset. Run after the cases are loaded, it fails with "people already exist".
2. Run the app on the iPhone against the local stack, with the phone and the Mac on the same Wi-Fi.
3. The cases give The Usuals "Holiday swap", Sam's event 17 days out, with Secret Santa on, no gift limit and nobody answered yet. Before step 1, as Sam, open its Secret Santa and set a $25 limit, so the line shows it.

**1. Going asks the question, with its headline on one line.**
1. As Jordan, open Holiday swap. (On a re-run, use any test person in The Usuals who hasn't answered its Secret Santa.)
2. Tap Going. Expect, inside the RSVP card, the question "Join Secret Santa too?" to open just after the tap. Under it: "Going doesn't add you. $25 limit · N in", then I'm in and Not this year side by side.
3. As it opens, expect the Secret Santa card and "Bringing anyone?" below to fold away in the same beat, so the page moves once, smoothly.
4. Expect the headline on one line. For the smallest phone, run it on an iPhone SE or the SE simulator at the default text size.
5. Settings › Accessibility › Display & Text Size › Larger Text, at the largest size. Expect the headline to wrap and nothing to be cut off or overlap. Put the size back.

**2. I'm in, and Not this year.**
1. From step 1, tap I'm in. Expect the question to fold, then the Secret Santa card to come back saying You're in, with the count one higher. Tap the card. Expect your wish list.
2. Sign in as another test person who hasn't answered. Open the same event, tap Going, then Not this year. Expect the question to fold, and the card to come back as before with its Not this year chip. Expect the count unchanged.
3. On that card, tap I'm in. Expect to join with one tap.

**3. Who is never asked.**
1. As someone who hasn't answered, tap Maybe. Then tap Can't go. Expect no question either time.
2. Now tap Going. Expect the question. Tap Maybe while it's open. Expect it to fold.
3. As Jordan, who is in from step 2, tap Can't go, then Going again. Expect no question.
4. As the person who said Not this year in step 2, do the same. Expect no question.
5. Settings › Accessibility › Motion › Reduce Motion on. Repeat step 1's Going on a fresh person. Expect the question and the card to crossfade quickly, with no sliding. Turn Reduce Motion off.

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
