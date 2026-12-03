### Steps on real phones

Sprint 12 adds one migration, `20261203052538_create_bring_list.sql`, and changes `send-push` (it gained the words for the `slot_removed` push). It needs two phones: Caleb's iPhone as Sam (the host) and a second phone or simulator signed in as Jordan. A third person, Taylor, helps for the push step (a second simulator, or switch Jordan's phone to Taylor). The two-phones-at-once line, the second-claim refusal, who can remove what and the pull down are also proved against the local stack by `test/local_stack/bring_list_local_stack_test.dart`; the steps below prove the same on real phones, and the parts only a phone can show.

**Before you start (all Caleb's)**

1. Push the migration: `supabase db push --remote --dry-run`, read it, then `supabase db push --remote`.
2. Redeploy `send-push` (the `slot_removed` words): `supabase functions deploy send-push`.
3. Install the build of the `sprint-12/bring-list` branch on both phones, pointed at live, in **profile** mode: `flutter run --profile --dart-define-from-file=.env.live.json`.
4. Sign phone 1 in as Sam and phone 2 as Jordan. Both are in The Usuals. Pushes are on for Jordan (and Taylor) in Settings.

**A. The switch, on create and edit**
1. As Sam, New event. Expect a Bring list switch, off. Leave it off, make "Cookout" tomorrow. Open it: expect no bring card on the event page.
2. Edit the event, turn Bring list on, Save. Expect the card on the event page and the bring list reachable from it.
3. Add two things ("Chips", "Ice"). Edit, turn Bring list off, Save. Expect the card gone, and the list not reachable on either phone.
4. Edit, turn it on again. Expect Chips and Ice back, as they were.
5. Make a second event with the switch on from the start. Expect an empty list with its empty state and an Add field.

**B. Add field**
1. In the list, tap Add. Type "Salad", tap return on the keyboard. Expect Salad added and the field still open, empty, keyboard up.
2. Type "Cups", return. Expect it added, still open.
3. Tap return with nothing typed. Expect the field to close.
4. Expect the phone's own keyboard and a light haptic on each add.

**1. Two phones claim the same thing at the same moment: one gets it, and the other is told it's taken.**
1. On both phones open the same list with "Chips" open. Count down "3, 2, 1" and tap Claim on both.
2. Expect one phone to hold Chips (the tile shows its name) and the other to show a toast that it is taken, with Chips showing the winner's name after.
3. Repeat three times with new things. Expect always exactly one winner, never two names.

**2. A second claim by the same person on the same event is refused.**
1. As Jordan, with Chips claimed, tap Claim on Ice. Expect Claim to be unavailable, or if the other phone had claimed in between, a toast saying you already have one (not two claims).
2. Tap Undo on Chips (Undo then claim another). Expect Chips open again, and a haptic. Now claim Ice. Expect it to work.
3. On the event page card, with Jordan holding nothing, tap the card's Claim. Expect it to claim and the card to show what Jordan brings.

**3. The person who added an unclaimed thing can remove it. Only the host can remove a claimed one, and that friend gets the push.**
1. As Jordan, add "Napkins" (nobody claims it). Remove it. Expect it gone, with no question asked.
2. As Jordan add "Burgers"; as Taylor claim it. As Jordan try to remove it. Expect not to be allowed.
3. Close the app on Taylor's phone (so the push arrives). As Sam (host) remove Burgers. Expect the ask-first sheet naming the thing and the friend, with Remove and Cancel. Tap Cancel once: nothing changes. Tap Remove: Burgers goes.
4. On Taylor's phone expect a push saying Sam took Burgers off the bring list. Tap it. Expect the app to open on that event's bring list, with Burgers gone. Expect the bell row too.
5. As Sam remove an unclaimed thing. Expect no sheet's friend line and no push to anyone.

**4. A claim made on one phone shows on another after a pull down.**
1. Open the list on phone 2. On phone 1 (Sam) claim Ice.
2. On phone 2 pull down. Expect Ice to show Sam's name, and the count ("1 of 3 claimed") to match.
3. Pull down on phone 1 after Jordan claims Chips: expect the same the other way.

**C. Cancelling the event**
1. As Sam, cancel the event that has a list. Expect the cancel sheet's words to say the bring list goes with it (read them aloud; they should be plain and say nothing is undone).
2. Confirm. Expect the event marked cancelled, and on Jordan's phone, after a pull down, the bring list gone and no Claim anywhere.

**D. Feel**
1. Claim, undo and add on a real phone. Expect the tile's motion to be the Motion 20 feel: a short settle, no text changing size, a light haptic on claim and add, a different one on remove.
2. On a loading list, expect the skeleton, not a spinner. Turn on Airplane mode and open a list: expect the error state with Try again; turn it off and tap Try again.

**E. Small phone and largest text**
1. On the smallest phone you have (or the small simulator), set the text size to the largest in Settings, Accessibility. Open a list with long names ("Homemade guacamole with the good chips"). Expect nothing clipped or overlapping: names wrap, Claim and Remove stay reachable, the Add field stays above the keyboard.

**F. Reduce Motion**
1. Turn on Reduce Motion in the phone's Settings. Claim, undo, add and remove. Expect a fast crossfade instead of the slide, and the same haptics.

| Done when | How it is proved |
| --- | --- |
| 1. Two phones claim at once | Local stack test (six rounds), step 1 on phones |
| 2. A second claim is refused | pgTAP, local stack test, step 2 |
| 3. Remove rules and the push | pgTAP and local stack test for the rows; the push arriving and its tap are phone steps (step 3) |
| 4. A claim shows after a pull down | Local stack test, step 4 on phones |
