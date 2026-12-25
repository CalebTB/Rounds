# Sprint 17 · Delete group

Built Dec 10, 2026 on `sprint-17/delete-group`, cut from Sprint 17's branch (`claude/project-thread-g2yye5`, pull request 66) and stacked on it. Caleb asked for it on Dec 10: a group's owner had no way to delete a group, only to transfer it. It isn't in a sprint's plan; Sprint 17's close, or the next `/handoff`, folds this note in.

## What was there before

Nothing an owner could tap. A group was deleted only by `delete_account`, when its owner was its last active member (Caleb, Dec 5, `20261205180701_sole_owner_delete_account.sql`). No board, build note, spec line or plan entry draws or names a Delete group.

## What was built

- **Delete group** on the owner's Group settings, the last row of the settings list, under Leave group. It is Leave group's row with the trash icon, in `danger`. A member never sees it.
- **It asks first**, with Leave group's sheet: "Delete The Usuals?", "It's gone for everyone, right away: its events, chats, bring lists and Secret Santa. This can't be undone.", then Delete group in `danger` over Cancel.
- **Then the group is gone for everyone,** its photo too, and the owner goes on as after a leave: to their next group, or Join or start a group.
- **While anything in the group is still owed on,** the row is turned off with "Settle up first." (`ManageOffRow`). A delete the server refuses for it says "Settle up first." in a toast, and the row turns off.
- A delete that didn't get through says "Couldn't delete The Usuals. Check your connection and try again." with Retry. One refused because ownership moved says so, as the other owner changes do.

No board draws any of it. It takes the look of Leave group's row (`MvpManageMember`) and sheet (`MvpManageLeave`), as the closest approved pattern.

## Schema changes

`20261210005000_delete_group.sql` adds two server functions, both security definer with the caller checked inside, and no table or policy:

- `group_has_unpaid_shares(group_id)`: whether any cost on any of the group's events, circle events included, still has an unpaid share. Owner only (RD021), as the owner may not be in every circle.
- `delete_group(group_id)`: the owner deletes the group. Refused with RD038 `unpaid_shares` while anything is owed. It deletes the group row, and the cascades take its events (with their RSVPs, polls and votes, chat, bring list, Secret Santa, reminders, guests and links), circles, invites, memberships and notifications, as the sole-owner delete account path already does. One-offs have no group and are untouched. The events' own guard (`refuse_delete_while_owed`) still catches a cost added meanwhile.

## Names added or changed

`delete_group` and `group_has_unpaid_shares`, in `docs/names.json`.

## Decisions made along the way

- **D1.** Delete works with members still in, but not while any cost in the group has an unpaid share (Caleb, Dec 10, on the decision card). The other choices were deleting any time, costs included, or only once the owner is alone.
- **D2.** No push tells the members (default, waiting on Caleb). Nothing in the app pushes for a removal either.
- **D3.** No toast after the delete (default). The owner lands somewhere else, which shows it, and the tab shell that would hold the toast is rebuilt on the way.

## Known bugs and rough edges

- **Other members' phones don't leave the group live.** Removing someone updates their membership, which Realtime delivers; deleting a group deletes the memberships, and Realtime can't filter or check a deleted row. A friend whose app is open on the group finds out the next time the app comes to the front, or the next time something they do is refused.

## Phone steps

On the local stack, after `supabase db reset --local` and `scripts/seed_cases.sh`.

1. **Owed on.** Sign in as Sam, open Crew, the group card, Group settings for The Usuals. Expect Delete group at the end of the settings list, grey, with "Settle up first." under it. Tap it: nothing happens.
2. **Alone.** Sign in as Taylor and open Group settings for Book Club. Tap Delete group. Expect "Delete Book Club?" with the line above, and Delete group in red over Cancel. Tap Cancel: nothing changes. Tap Delete group again, then Delete group in the sheet. Expect Join or start a group.
3. **With a friend in it.** Sign in as Riley, start a group, and copy its code from Invite. Sign in as Morgan and join with the code. Sign back in as Riley, open Group settings and delete it. Expect Join or start a group. Sign in as Morgan: expect Join or start a group too.
4. **Large text.** At the largest text size, repeat step 1: the row and its line wrap and nothing is cut off.

## Checks

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- The database tests: all 85 files pass, 3,513 tests, with `supabase/tests/delete_group_test.sql` (30) new and `crew_access_test.sql`'s list of security definer functions taking the two new ones.
- Flutter: `test/features/manage/manage_delete_test.dart` (10) new; see the pull request for the full suite.
