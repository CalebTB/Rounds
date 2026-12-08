### Steps on real phones

Sprint 16 is Multiple groups: a selector in the top bar, the last group remembered, per-group mute, pushes that open the right group, invite links for a second group, and 8-character invite codes. Every step below is for the iPhone, against the local stack. Nothing of Sprint 16 is on the live Supabase project (decision 4 in `docs/sprints/sprint-16.md`), so don't point the phone at live.

The tests prove what a fake phone can, in `test/done_when/sprint16_done_when_test.dart`:
- switching groups puts the new group on every tab, and nothing of the old one stays on any stack (line 1);
- closing and reopening comes back to the last group, and a remembered group they have left is ignored (line 2);
- one group keeps the wordmark and shows no selector; two show the selector (line 3);
- a tapped push about another group selects it and opens what it is about (line 5);
- an invite link for a second group adds it and the first stays (line 6);
- leaving one group leaves the others, and the people in them, untouched (line 7);
- an 8-character code shows as two groups of four, and a 6-character code typed in Join is accepted (line 9, the app's half).

The server's half is in tests that run without a phone:
- who is pushed, and muted groups getting nothing, in `supabase/tests/notifications_group_test.sql` and the send-push function's tests (line 4);
- a member of one group reading nothing from another, in `supabase/tests/group_isolation_test.sql` and `multiple_groups_test.sql` (line 8);
- 8-character new codes and 6-character old ones still joining until they expire, in `supabase/tests/invite_code_length_test.sql` (line 9);
- each test person's case, with `scripts/seed_cases.sh --check` running `supabase/seeds/cases_test.sql` (line 10).

The steps below prove what only a phone can.

**Before you start**

1. Run `supabase db reset --local && scripts/seed_cases.sh`, then `scripts/seed_cases.sh --check`. Expect it to pass.
2. Run the app on the iPhone against the local stack (the phone and the Mac on the same Wi-Fi).
3. For steps 4 and 5, have a second phone, or a teammate, signed in as another test person.

**1. Switching between two groups shows only that group.**
1. On the "Sign in as" list, choose the person with two groups.
2. Expect the selector in the top bar, in place of the wordmark, on Home, Plans, Crew and Money.
3. Tap it, pick the other group. Expect the menu to close and the name in the pill to change.
4. Go through every tab. Expect only the new group's events, people and money, and nothing of the first.
5. Go back to the first group and check the same.

**2. Closing and reopening comes back to the last group.**
1. As the two-group person, switch to the group that isn't the oldest.
2. Force-quit Rounds and open it again.
3. Expect to land on that group, its name in the pill.

**3. One group shows the wordmark and no selector.**
1. Sign in as the person in one group.
2. Expect the Rounds wordmark on Home, no selector, and the profile circle.

**4. Muting one group stops its pushes and no other group's.** Needs two groups and a second phone or a teammate.
1. As the two-group person on phone A, open Manage group for the first group and turn Mute on. Expect the switch to stay on.
2. On phone B, as a member of both groups, post a chat message or change an event in the first group. Expect no push on phone A.
3. On phone B, do the same in the second group. Expect a push on phone A.
4. Turn Mute off. Expect the first group's pushes again.
5. In the profile, open Your groups. Expect the muted group to show it.

**5. A push for another group, tapped, opens the app in that group.** Needs the second phone.
1. On phone A, select the first group and leave the app in the background.
2. On phone B, post in the second group. Tap the push on phone A.
3. Expect Rounds to open in the second group, its name in the pill, on what the push was about.
4. Repeat with the app force-quit. Expect the same.

**6. An invite link for a second group adds it.**
1. As the person in one group, open an invite link for another group, from Messages or Notes.
2. Expect the invite, with the choice to join. Tap Join.
3. Expect the new group added, the selector now in the top bar, and the first group still in the menu.

**7. Leaving one group leaves the others untouched.**
1. As the two-group person, open Manage group in one group and tap Leave group, then confirm.
2. Expect to land in the other group, with all its events and people as before.
3. The group left is gone from the selector, or the wordmark is back if it was the last but one.

**8. A member of one group reads nothing from a group they aren't in.**
1. The access tests prove it. On the phone, sign in as the person in one group.
2. Expect no sign anywhere of the other groups' names, events, chat or money.

**9. A new invite code is 8 characters, and an older 6-character code still joins.**
1. In Invite, expect a new code of 8 characters, written as two groups of four. Copy it. Expect the plain code on the clipboard, with no space.
2. As the person with no group, paste it into Join. Expect to join.
3. In the local database, make a 6-character code live (`select create_invite ...` as its owner, or use the seeded unused invite). Enter it in Join. Expect to join.

**10. Signing in as each of the seven test people shows that person's case.** Sign in with "Sign in as", one by one, after the reset and seed.
1. No profile: Make your account first.
2. No group: Join or start a group.
3. Alone in a group: Home with the wordmark, and only themselves in Crew.
4. One group: Home with the wordmark, no selector.
5. Two groups: the selector, listing both.
6. An unused invite: the invite code still good, in Invite.
7. Three busy groups: the selector lists three, each with its next event and what's waiting.
