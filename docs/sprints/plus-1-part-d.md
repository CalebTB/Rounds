# Rounds+ piece 1 · Part D · Leaving while you pay

Built Dec 28, 2026 on `plus-1/leaving`, from `docs/sprints/plus-plan.md` with amendment 2 (approved by Caleb, Dec 27, 2026), Part D. Cut from `dev` at `1f72f1a`, with Part G in it. Pull request 204 into `dev`: "Plus 1 · Part D: leaving while you pay".

The close folds this note into the piece's own note.

## What was built

The phone's side of Done when 7 and Decided 3. "Leave The Usuals?" (`V2PlusLeave`), "Delete The Usuals?" (`V2PlusDelete`) and "Delete your account?" (`V2PlusDeleteAccount`) each gain a yellow line over their buttons, "Apple keeps charging you", with what happens next and Open Apple. It shows to the person who pays for a pass that still renews, a test pass too, and to nobody else. The red button works as before.

- **In `lib/features/plus/leaving/`:** the line (`AppleChargingLine`), what it says about one group (`GroupChargingNotice`) and about an account (`AccountChargingNotice`), the groups you pay for (`paidGroupsProvider`), and the day in "until Jan 9" (`keepsPlusUntil`).
- **One optional spot, `notice`,** over the buttons of `askFirst` and `showAppConfirmSheet`. Empty, a sheet is laid out as it was.
- **It keeps itself current.** The pass is read again when Rounds comes back to the front and when a pass changes live, so turning renewal off with Apple folds the line away once the server has heard.

## What was left out, and why

- **A warning for someone who left a group they still pay for** and later deletes their account. The plan doesn't have it, and it needs a server change. See Known bugs.
- **A buyer the owner removes** isn't warned (Decided 21).

## Schema changes

None.

## Decisions made along the way

D1 is the coordinator's (Dec 28, 2026), correcting the plan's file list. The rest are defaults. All wait on Caleb.

- **D1: two files outside "Owns".** The Delete account sheet is opened in `lib/features/settings/settings_account_actions.dart` through `lib/core/widgets/sheet/app_confirm_sheet.dart`, not in `delete_account_flow.dart`, which the plan named and which stays untouched.
- **D2: the sheet opens at once** and doesn't wait for the server. If the answer comes a moment later, the line opens above the buttons, which don't move. If the pass can't be read there is no line, and the sheet still works.
- **D3: no day is promised in Apple's days of grace.** Those end the moment the buyer leaves, so leaving then says only "Rounds can't stop it. Turn off renewal first."
- **D4: the day has its year only when it is a year or more away.** The board writes "Jan 9". A yearly pass bought today would otherwise read as ending today.
- **D5: a phone with no store shows the words without Open Apple.** On Android nothing can open Apple's page, and the pass page there has no Manage either.
- **D6: two groups read "You pay for The Usuals and 1 more",** the one bought first named, following Decided 20's "and 2 more".

## Names added or changed

None in `docs/names.json`.

## For the other parts

- **S:** Open Apple calls `PlusStore.manage()` and shows where `canBuy` is true. Until S is in, a release build shows the words with no button.
- **The Join:** the goldens of `V2PlusLeave` and `V2PlusDelete` show Group settings behind the sheet, so C's Rounds+ row may move them.
- **B, C:** the shots pass `FakePassRepository` to `pumpApp` themselves. `BoardWorld` has no `passes` yet, and overriding the provider through its `overrides` fails, since `pumpApp` already does.

## Known bugs and rough edges

- **Leave a paid group, keep renewal on, then delete your account: no warning.** The access rules show a pass only to the group's members, so `paidGroups()` can't return it. Checked on a scratch database: the buyer sees their pass before leaving and not after. The same goes for a buyer the owner removed. The fix is a server function that gives a person the groups they pay for, by name, whether or not they are still in them. It is Caleb's call.
- **"Photos" is missing from Delete group's sentence.** The board reads "its events, chats, photos, bring lists and Secret Santa"; the app's sentence, from before photos, leaves them out. Everyone sees it, and this part leaves the sheets unchanged for everyone else, so it was left alone.
- **Open Apple can still be tapped while the account is being deleted.** It opens Apple's page and the deletion goes on.

## Done-when checks

| Line | How it was checked |
| --- | --- |
| The line shows for the buyer of a renewing pass, on all three sheets | `test/features/plus/leaving/leaving_test.dart` |
| And for nobody else: never had it, someone else pays, renewal off, ended | The same file, each on all three sheets |
| It doesn't block | The same file: the red button leaves, deletes the group, deletes the account |
| The sheets are unchanged for everyone else | No existing golden changed |

## Phone steps

In a debug build. "Open Apple" does nothing there: the stand-in store has no subscription to show. The close checks it after a real purchase.

1. Turn a test pass on, in the SQL editor of the local stack or `staging-dev`, never live. Put in the name of the person you sign in as and of a group they are in. Run it again with `'off'` when done.

   ```sql
   begin;
   select set_config('request.jwt.claims', json_build_object('sub', p.id, 'role', 'authenticated')::text, true)
     from public.profiles p where p.display_name = 'Jordan';
   select public.set_test_plus(g.id, 'active') from public.groups g where g.name = 'The Usuals';
   commit;
   ```

2. As Jordan: Group settings, Leave group. The yellow line says The Usuals keeps Rounds+ until a day 30 days from now. Cancel.
3. As Jordan: Settings, Delete account. It says "You pay for The Usuals." Cancel.
4. Run step 1 again with `'Sam'`, who owns The Usuals. As Sam: Group settings, Delete group (it is turned off while anything in the group is owed, so settle that first or use a group with nothing owed). The line is there. Cancel.
5. As Jordan again, who no longer pays: Leave group has no yellow line. Cancel.

## Checks

- `python3 scripts/check_all.py`: clean (326 built boards, 9 tour stops).
- `flutter analyze`: no issues.
- The board shots: 652 passed, six new goldens, none changed.
- The tests of Group settings, Settings, one-offs, bring lists, birthdays, Rounds+, the shared widgets and the words: 1,702 passed. The rest of the suite is CI's on the pull request.
- `/design-check`: the three sheets match their boards. Its one must-fix is the first line under Known bugs, which is outside this part.
- No database change, so no database tests. The SQL in the phone steps was run on a scratch database.
