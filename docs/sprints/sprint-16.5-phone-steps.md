### Steps on real phones

Sprint 16.5 is Circles: a smaller set of people inside a group, an event for just them, and costs that stay inside the circle. Every step below is for the iPhone, against the local stack. Nothing of Sprint 16.5 is on the live Supabase project, so don't point the phone at live.

The tests prove what a fake phone and the database can, with no phone:
- who sees a circle on the Crew tab, who sees Edit, and what someone taken out of a circle sees, in `test/features/circles/circles_done_when_test.dart`, `crew_circles_test.dart`, `circle_screen_test.dart` and `circle_form_test.dart`;
- Who's it for, and sending an event to a circle, in `test/features/event_form/whos_it_for_test.dart`;
- a cost on a circle event offering only the circle's people, in `test/features/expense_form/circle_split_test.dart`;
- who can read a circle's event, its chat, bring list, costs, Secret Santa, bell rows and calendar feed; creator-only edit and delete; refused splits; someone taken out keeping their share; leaving the group, in `supabase/tests/circles_test.sql`;
- a circle event's push going only to people still in the circle, in `supabase/functions/send-push/membership_test.ts` and `send_pending_test.ts`;
- each test person's circle case, with `scripts/seed_cases.sh --check` running `supabase/seeds/cases_test.sql`.

The steps below prove what only a phone can.

**Before you start**

1. Run `supabase db reset --local && scripts/seed_cases.sh`, then `scripts/seed_cases.sh --check`. Expect it to pass.
2. Run the app on the iPhone against the local stack (the phone and the Mac on the same Wi-Fi).
3. For steps 2, 4 and 5, have a second phone, or a teammate, signed in as another test person. Pushes only arrive on a phone that is signed in as that person.

**1. Someone makes a circle of three, and only those three see it on the Crew tab.**
1. "Sign in as" Sam. Open Crew. Expect the Circles section above Members, with Climbers, and a New circle tile.
2. Tap New circle. Give it a name, pick two people from the group, tap Create. Expect the circle to open with three people, Sam first and "Started it" under him.
3. Back on Crew, expect the new circle's tile beside Climbers, with "3 people" and their faces.
4. Sign out. "Sign in as" each person you picked: expect the tile. Then someone you didn't pick, such as Jordan: expect no tile, and no sign of the circle anywhere.

**2. An event for a circle reaches only the people in it.** (second phone)
1. As Sam, tap New event on the Climbers circle. Expect the button to read "Send to Climbers". Fill it in and send.
2. On the second phone, signed in as Alex, expect the push, the event on Home and Plans, and a bell item.
3. Signed in as Jordan (in no circle), expect none of it: no push, no event on Home or Plans, no bell item.
4. Subscribe to the calendar feed as Alex and as Jordan. Expect the event in Alex's only.

**3. Whoever started a circle renames it and changes who's in. Nobody else sees Edit.**
1. As Sam, open Climbers. Expect Edit. Tap it. Expect the sheet filled in with the name and who's in.
2. Rename it and take one person out, tap Save. Expect the new name and the smaller list.
3. Sign in as Alex, open the same circle. Expect no Edit.

**4. Someone taken out of a circle stops seeing its events.**
1. As Sam, take Priya out of Climbers (step 3).
2. As Priya, open Home, Plans and the bell. Expect the circle's event gone from each, and no Climbers tile on Crew.
3. If Priya has the event open, go back and open it again from a list. Expect it isn't there.

**5. Leaving the group takes you out of all its circles.**
1. As Alex, open Manage group and tap Leave group, then confirm.
2. As Sam, open Climbers. Expect Alex gone from who's in.
3. Have Alex join again with the invite. Expect Alex in no circle: coming back restores none.

**6. The access tests prove someone outside the circle can't read that event, its chat, its bring list, its costs or its Secret Santa.**
1. The access tests prove it, in `supabase/tests/circles_test.sql`. On the phone, sign in as Jordan.
2. Expect no sign of a circle event's name in Home, Plans, the bell, Money or Secret Santa, and none in a push.

**7. A cost on a circle event can only be split among the circle's people. It shows in their balances and nobody else's.**
1. As Sam, open the Climbers event, tap Costs and add one. Expect only Climbers' people on the list.
2. Save it. Under Money, expect Alex's and Priya's balances to change.
3. Sign in as Jordan. Expect Money unchanged and the cost nowhere.

**8. Someone taken out of a circle still sees and can settle a share they owe on its event.**
1. With the cost from step 7, take Priya out of Climbers.
2. As Priya, open Money. Expect the share she owes Sam still there, with the amount.
3. Settle it. Expect it marked paid. Expect the event itself can't be opened from Priya's lists.

**9. Signing in as Sam, Alex and Jordan on the local stack shows their circle cases.** After the reset and seed.
1. Sam: Crew shows Climbers with three people, Sam started it, and Edit on it.
2. Alex: Crew shows Climbers, with no Edit.
3. Jordan: Crew shows no circles, only New circle.
