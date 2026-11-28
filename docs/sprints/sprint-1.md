# Sprint 1 · Crew and invites

Dates: Nov 28 to Dec 2, 2026. Status: in progress, paused on Nov 28 partway through. The work so far is committed and pushed on `sprint-1/crew-invites`. "Where work resumes" at the end says what's left.

## What was built

So far, as of the Nov 28 pause. Every screen below was built by its own builder, design-checked against its boards by a reviewer who didn't write it, then fixed.

- **Database:** see "Schema changes".
- **Groundwork,** shared by every Sprint 1 screen:
  - **Data:** the profile and crew repositories, each behind an interface. Share, the clock and the `app_config` name limits sit behind interfaces too.
  - **Setup gate** (`lib/core/setup/`): a signed-in person with no profile goes to Your profile, with a profile but no group to Join or start a group, and otherwise to the tabs. The waiting place in between has a quiet loader, and a Try again if the look-up fails.
  - **Routes:** `setupRedirect`. Invite to group sits inside the Crew branch. Going into the tabs is a fade. Motion 23's tab bar slide-up is built.
  - **Shared components:** `StepDots` and `AppTopBar.steps`; `GroupCard` and `GroupLetterTile`; `CopyButton` (Motion 12); `AppRefresh` (Motion 13 pull to refresh, the logo's circles gathering); `RiseIn` (Motion 23's blocks); `PushUnder` (Motion 10's drift and dim under a push). There's also `AppPickerField` and `AppMonthField` (a wheel on iPhone, a menu on Android), and the toast's Settle entrance (decision 18).
  - **The text field gained:** input formatters, a length limit in code points, Motion 15's shake, and `errorRing`.
  - **Strings:** every Sprint 1 line is in `lib/l10n/app_en.arb`.
  - **Test fakes** for each new interface are in `test/support/`.
- **Your profile** (`MvpProfile`): first name, Month from the twelve, Day and Year on the number pad, and the year note. Step 1 of 2. Continue saves and pushes Join. Each field is checked when you leave it and again on Continue. No photo badge and no reminders switch.
- **Join or start a group** (`MvpGroup`, `MvpGroupBadCode`, `MvpGroupNew`): the Join and Start cards. The bottom button reads Continue, Join group or Create {name}, following what was typed. A bad code shakes the field and gets its own line for mistyped, expired, already in a group and no profile. Step 2 of 2. The back arrow only shows over Your profile (decision 17). No QR button.
- **Crew tab** (`MvpCrew`, `MvpCrewSolo`): the group card with the member count and the coral Invite, then Members: you first, then by name, each with their birthday month and day and an Owner chip. Just-you gets the empty state. There's a skeleton, Try again, pull to refresh, and a toast when a pull down fails. No birthdays strip, settings button or member profiles.
- **Invite to group** (`MvpCrewInvite`): pushed from Crew with the tab bar. The Code row with Copy (Motion 12), Share full width through the share interface, and "Works until {date}." No QR, link row or Make a new link.
- **Home for a new group** (`MvpHomeNew`, `MvpHomeNewJoined`): the group card, then Get started's two steps. Step 1 ticks and turns into Invite more once a friend is in. Start is disabled until Sprint 2. Motion 23 plays once after starting or joining, with the "You're in" toast on Settle and a light haptic. Pull to refresh.
- **Android toolchain:** decision 14.

Tests at the pause:
- `flutter test`: 635 pass, 1 is skipped (with its reason), and 7 fail (see "Known bugs and rough edges").
- `flutter analyze` is clean.
- `check_all.py` is clean over 287 Dart files.
- `selftest.py`: 65 of 65.
- Database: 302 pass, as of the last run at 11:20. Nothing under `supabase/` has changed since. At the pause Docker was stopped, so they couldn't run again.

## What was left out, and why

The sprint's "Not yet" line: photo, pay links, the invite link, QR and Text it, Make a new link, member profiles, group settings, the next-birthdays strip. Each board part that belongs to one of them is left off the screen, and so is its column or table.

## Schema changes

`20261128163602_create_crew_and_invites.sql`:

- **Tables:** `profiles`, `groups`, `memberships` and `group_invites`, with row-level security, policies and grants in the same file. Every default privilege is revoked, then only what each role needs is granted back.
- **Server functions:**
  - `start_group(group_name)`: makes the group and the caller's owner membership.
  - `join_group(invite_code)`: joins by code, in any case, with spaces and hyphens ignored.
  - `group_invite(group_id)`: returns the live invite, or makes a fresh one good for 7 days.
- **Internal functions:**
  - `is_group_member(group_id)`: the one membership helper every policy calls.
  - `new_invite_code()`: draws 6 random characters with no bias.
  - `enforce_max_length()`: the trigger that checks names against `app_config`.
- **`app_config` rows:** `display_name_max_length` and `group_name_max_length`, both 40.
- **Errors** the app tells apart by code: RD001 not signed in, RD002 no profile, RD003 already in a group, RD004 no such code, RD005 expired or revoked, RD006 not a member, 23514 a bad name. They are listed at the top of the migration.
- **Tests:** 289 new database tests in 8 files (302 with the 13 from Sprint 0).

How it was checked:

- Three audits ran in parallel: the access audit, an attacker, and a check against the plan and these decisions.
- The attacker found two must-fixes, both fixed:
  - Definer functions could be hijacked through a caller's temporary schema. Every function now sets `search_path = pg_catalog, pg_temp`, and `definer_search_path_test.sql` proves it.
  - Unicode line breaks got past the one-line name checks.
- Names made only of invisible characters, or carrying text-direction controls, are now refused too.
- A separate check confirmed each fix.

## Decisions made along the way

Decided by Caleb on Nov 28, before building:

1. **Invite to group is a pushed screen,** as `MvpCrewInvite` draws it (back to Crew, with the tab bar), not a sheet as the plan's entry calls it.
2. **Share stands alone** on Invite to group, now that Text it waits: full width, plum (the primary button).
3. **The invite footnote gives the real end date:** "Works until Sat, Dec 5.", formatted on the phone from the invite's `expires_at`, not "Works for 7 days".
4. **Invite codes are 6 characters** from letters and digits that can't be misread: no 0, O, 1, I or L. Typed in any case, with spaces ignored. The board's 4-character code is a sample.
5. **Birthday entry:** Month picks from a list of the twelve months; Day and Year are typed on the number pad. The phone's own date picker always needs a year, and the year is optional.
6. **The Birthday reminders switch waits,** with its column, until pushes exist. Nothing would send a reminder in December.
7. **Two step dots, not three:** Your profile is step 1 of 2, Join or start a group is step 2 of 2. Pay links isn't in December. Join's back arrow returns to Your profile.
8. **Home has no "+" yet,** and step 2's Start shows but is disabled, until Sprint 2 builds Create event. The bell waits too.
9. **One group per person:** the server refuses a second start or join while you're in a group. Joining your own group again just opens it.
10. **`profiles` gets only Sprint 1's columns:** name and birthday. Pay links, photo, the calendar token, the bell's seen time and `deleted_at` come with their own sprints.
11. **`share_plus`** opens the phone's share sheet (a new package). Copy uses Flutter's own clipboard, and the haptic is Flutter's own.
12. **No offline banner yet,** since nothing is saved on the phone. A failed first load shows the error state with Try again. A failed pull down keeps what's on screen and says so in a toast.

Decided by Caleb on Nov 28, during the build:

13. **The limit on wrong code guesses waits for Sprint 4.** The audit measured about 4,400 guesses a second against the local stack, with nothing to slow a script down, so a 6-character code could be found in about a day. That only matters once anyone can sign in: live sign-ups are off and only the test people have accounts until Sprint 4. Sprint 4 adds the limit before friends get the build: a small attempts table (a new name for `docs/names.json`), a "too many tries" refusal after about 10 misses an hour, and its wording.
14. **The Android build is fixed in this sprint** (Caleb, Nov 28). Flutter 3.50 refuses Gradle below 9.3.1, the Android Gradle plugin below 9.1.1 and Kotlin below 2.4.10. The Sprint 0 project pinned 8.14, 8.11.1 and 2.2.20, so no Android build could run. It now matches Flutter 3.50's own app template:
    - Gradle 9.5.0 in `android/gradle/wrapper/gradle-wrapper.properties`;
    - the Android plugin 9.3.1 and Kotlin 2.4.20 in `android/settings.gradle.kts`;
    - in `android/app/build.gradle.kts`, the template's `kotlin { compilerOptions }` block replaces `kotlinOptions`, and `kotlin-android` is no longer applied;
    - the two flags Flutter's migrator adds for the 9.x plugin, `android.newDsl=false` and `android.builtInKotlin=false`, in `android/gradle.properties`.

    `flutter build apk --debug` builds `app-debug.apk` on Nov 28. It hasn't been run on an Android phone or emulator yet.
15. **The builders' new wording is approved as written:** about 35 Sprint 1 lines in `lib/l10n/app_en.arb` that no board drew. They are Your profile's errors and "Saving"; Join's field label "Invite code" (the boards' "Invite link or code" names the link, which waits); the join and start errors and their working labels; the load-failure lines for the waiting place, Crew, Invite to group and Home; the share sheet failing; the wheel's "Done"; and Home's joined-names and friend-count lines.
16. **Two board lines that mention money stay as drawn:** Crew's "Invite friends to see their birthdays and settle up in one tap." and Home's "Plans, birthdays and who owes who show up here once your crew is in."
17. **Join shows its back arrow only when Your profile is underneath it** in the same visit. On a cold start that opens on Join (a profile saved, no group yet), Join is the only step left: no back arrow, and the phone's own back leaves the app. Nobody can read `birth_year` back, so a fresh Your profile could overwrite what was saved.
18. **The "You're in" toast arrives on Settle in `duration-base`,** as Motion 23 draws it. Every other toast keeps Motion 12's Glide, so the shared toast gains a curve option.

Decided while building the database, within the rules. Caleb was told on Nov 28 and kept them:

- **Name limits live in `app_config`:** first name and group name, 40 characters each, checked by a trigger. The app reads the same numbers.
- **Nobody can read `birth_year`,** its owner included. The Sprint 1 app never reads it back, and the edit form in Sprint 11 needs its own way to show the owner their year. Because of this the app names its columns: `select *` on `profiles` is refused.
- **`created_at` on `profiles`, `groups` and `group_invites`:** the data model doesn't list these. `profiles.created_at` bounds the birth year, and `group_invites.created_at` anchors the 7 days.
- **`join_group` checks your own group before it looks at any code.** Someone already in a group gets their group back for one of its own codes, and "already in a group" for any other, real or not. So it reveals nothing about other groups' codes.

Decided while building the groundwork, within the rules:

- **A screen reader hears "Refreshing" during a pull down,** as the motion boards label it. The Loading README says "Loading"; Sprint 0's rule is that the motion board wins where the two disagree.
- **Pull to refresh with Reduce Motion on:** the list stays where it is, all of it showing, and the loader fades in over its top. No board draws this case.
- **The waiting place sits on `bg`.** The Loading README puts a cold start's loader on `plum`, carrying on from the launch animation. That animation isn't built yet, so a plum ground would flash on every quick start. It goes plum when the launch animation comes.
- **Profiles are saved by insert, then update** if the row exists. A PostgREST upsert needs update on `id` and select on `birth_year`, which nobody has. Neither step reads the row back.
- **Sprint 0's placeholder lines for Home and Crew** (`homeEmptyTitle`, `homeEmptyMessage`, `crewEmptyTitle`, `crewEmptyMessage`) go unused once those screens are built. They stay until `/prune` removes them with Caleb's yes.

New wording, approved with them:

- Join card note: "Type the code a friend sent you." It replaces the board's link and QR line, and the QR button is left out.
- Invite to group: "Anyone with the code joins The Usuals."
- Home step 1 note: "Send them the group code."
- An expired code: "That code has expired. Ask for a new one." A mistyped code keeps the board's line.
- The share message: "Join The Usuals on Rounds with the code K7Q2XM." The app name comes from the app config.
- A failed pull down: "Couldn't refresh. Check your connection and pull again."

Motions, as restated and agreed: Motion 23 plays once, on the first Home after starting or joining a group, with the board's toast "You're in The Usuals" for both. The kit tiles these screens show are built with them: Motion 12 · Copy invite link (Copy turns to Copied), Motion 13 · Pull to refresh, and Motion 15 · Field error + fix (a bad code shakes once). The skeleton stays static until Home's loading board in Sprint 2.

## Waiting on Caleb

Found by the screen builders and their reviewers on Nov 28. Each is built as described here until Caleb says otherwise.

1. **Home's disabled Start once a friend has joined.** `MvpHomeNewJoined` draws it coral, as the main action. The Button README's disabled look is grey. Built grey for now. Either AppButton gets a "can't tap but keeps its colours" look, or grey stands for December.
2. **The "light success" haptic** (Motion 23). It's built as `HapticFeedback.lightImpact`, like Copy and the switch. Flutter 3.50 also has `HapticFeedback.successNotification` (iPhone's success pattern).
3. **The group letter tile** shows "T" for "The Usuals", where the boards draw "U". Should a leading The, A or An be skipped?
4. **Dates use the app's language (English),** not the phone's region, for birthdays and "Works until". A region-aware format means an app-wide change to the strings' locales.
5. **Motion 13's new-row rise and mint flash after a pull down** isn't built. Its board times the flash at 1200 ms, and no duration token matches.
6. **Invite to group without the QR:** the Code group sits `space-4` under the callout. Its row is 60 tall where the board's is `row-min` (56), because Copy keeps a 44-point tap target.
7. **On iPhone the number pad has no return key,** so Day has no Next and Year no Done. Continue stays reachable above the keyboard. Keep the number pad (decision 5), or use a keyboard with a return key.
8. **Motion 15's "fix" half** isn't built: a corrected field going mint with a check. The restatement scoped this tile to the shake.
9. **Unused fields:** `CrewGroup.ownerId` and `CrewMember.joinedAt` are only read by `==`. For `/prune`, with Caleb's yes.
10. **Large text:** at about 3.1x on the 320x568 phone, the owner's row on Crew is taller than the space under the pinned title. It still scrolls. The hand-off already asks about 3.1x and the pinned title.

## Names added or changed

- **Server functions,** added to `docs/names.json`: `is_group_member`, `start_group`, `join_group`, `group_invite`, `new_invite_code` and `enforce_max_length`.
- **Tables:** none new to the list. `profiles`, `groups`, `memberships` and `group_invites` were already listed.
- **Routes** (`lib/core/navigation/app_routes.dart`): `/setup`, `/profile`, `/profile/join`, `/join` and `/crew/invite`.
- **`app_config` keys:** `display_name_max_length` and `group_name_max_length`.

## Known bugs and rough edges

- **7 Flutter tests fail at the pause.** Each is an older shared test whose expectation this sprint deliberately changed. None of them is in a screen's own tests.
  - `test/core/navigation/app_tabs_test.dart`, "signed in, the app opens on Home and the three tabs switch", and `test/app_phone_sizes_test.dart`'s four "each tab root: nothing is clipped" cases. Both still expect Sprint 0's empty Home and Crew.
  - `test/core/navigation/setup_flow_test.dart`'s two cold-start Join cases. They expect the back arrow that decision 17 removed. The doc comment on `AppRoutes.join` says the same and is out of date too.
- **The "Refreshing" label isn't applied yet.** The pull-down loader still tells a screen reader "Loading".

- **No limit on wrong code guesses** (decision 13). Sprint 4 adds one before friends get the build.
- **A group's owner can't be deleted** while ownership transfer doesn't exist: `groups.owner_id` has no on-delete action. Sprint 4 removes the test people from the live project, and a test person who owns a group will block that. Remove their groups first.
- **Supabase's own `supabase_functions.http_request`** (database webhooks, outside our migrations) has the same temporary-schema weakness. It needs a direct database login, which no app user has, and webhooks aren't used.
- **Not tested by the suite:**
  - Two members asking for the invite at the same moment. It was checked once by hand: the second caller waits on the lock and gets the same code.
  - One person starting and joining at the same moment.

## Done-when checks

None run yet. Each is still to be turned into a test or a phone step.

## Where work resumes

In this order, on `sprint-1/crew-invites`:

1. Start Docker (its disk image is on the Coding drive) and `supabase start`, then `supabase db reset` and `supabase test db`. Expect 302 passing.
2. Bring the 7 outdated tests up to date with this sprint's screens and decision 17, without weakening any of them. Fix the `AppRoutes.join` comment. Give the pull-down loader the "Refreshing" label (a new string, `refreshingLabel`). `flutter test` should then be all green.
3. Use the `test-writer` subagent to turn the five "Done when" lines into tests and written phone steps:
   - a full two-person run through the real repositories against the local stack;
   - a brand-new person walked through Your profile and Join to Home;
   - the expired and mistyped codes;
   - the four tables read from outside the group (already proven in `crew_access_test.sql`);
   - Share's message.
4. `/design-check` once more on all five screens together. Then run the app on the iPhone simulator against the local stack, and compare each screen with its board. This needs a git-ignored `.env.json` holding the local URL and publishable key (`supabase status`) and the local test password.
5. Ask Caleb about the "Waiting on Caleb" list, and whether to push the migration to the live project (`supabase db push --remote`, after `--dry-run`).
6. `/handoff`, then open the pull request for Caleb to merge.

## Where the next sprint picks up

Sprint 2 · Events and RSVP, once Caleb marks Sprint 1 done. Its first tasks are written at the end of Sprint 1.
