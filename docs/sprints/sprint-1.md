# Sprint 1 · Crew and invites

Dates: Nov 28 to Dec 2, 2026. Status: in progress. The code, tests and checks were finished on Nov 28 and are on `sprint-1/crew-invites`, with a pull request for Caleb to merge. Marking the sprint done is Caleb's, after the phone steps in "Done-when checks".

## What was built

Every screen below was built by its own builder, design-checked against its boards by a reviewer who didn't write it, then fixed.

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
- **Home for a new group** (`MvpHomeNew`, `MvpHomeNewJoined`): the group card, then Get started's two steps. Step 1 ticks and turns into Invite more once a friend is in. Start keeps its board colours but can't be tapped until Sprint 2 (decision 19). Motion 23 plays once after starting or joining, with the "You're in" toast on Settle and the phone's success haptic (decision 21). Pull to refresh.
- **Android toolchain:** decision 14.
- **After the final design check (Nov 28),** decisions 19 to 22 and 28 are in the code, and so are the check's fixes:
  - **Dates** follow the phone's region with English words (decision 22): `lib/l10n/app_locale.dart` picks the phone's first English locale, region kept, or US English, and makes the strings with that region, so every date in the strings file follows it.
  - **The letter tile** skips a leading The, A or An (`groupInitial`, decision 20).
  - **Every phone-size test also runs at 3.1x** (decision 28). What clipped there is fixed:
    - A one-word title in the top bar and the tab labels shrink to fit on one line instead of breaking the word.
    - A row's trailing chip or button goes under its words when it would take more than half the width (`TextAndEnd`), as iPhone's own rows do.
    - Month values shrink to fit rather than break "September".
    - A toast's action goes under its message once it would take a third of the width, and a message taller than its room scrolls inside the toast.
    - The setup steps' main button gives way and scrolls with the content once it would take three quarters of the room (`PinnedActionBody`).
  - **One load pattern on Home, Crew and Invite:** `LoadView` gives up after 10 seconds. On Home and Crew every state can be pulled down: on content a pull down refreshes, and on the skeleton or the error state it tries again. Invite to group isn't pulled down, as its board draws it; its error state has Try again. `AppRefresh` gives a pull down up after the same 10 seconds, with the failure toast. Home's provider timeout is gone.
  - **Board details:** Crew's just-you empty state has the board's spacing (no space above, `space-6` below), and Copy has no padding above and below its label, like the small button.
- **After three rounds of size sweeps (Nov 28).** Checkers who didn't write the code pumped every screen on three phones (320, 390 and 430 pt), at 1x, 2x and 3.1x text, with Bold Text off and on, and measured every paragraph, button and hairline. Each round's fixes were checked again by a fresh checker, and the second and third rounds' new tests were shown to fail with the fix taken out. Fixed:
  - **The month wheel's Done** had a yellow underline on iPhone: the wheel's sheet had no Material under it. Found on the simulator.
  - **A word breaks only when it is wider than its whole box.** Where a word didn't fit, a chip, a letter tile, an avatar stack, a step's circle, a toast's icon or a button's loader now moves above or below the words instead of squeezing them (`TextAndEnd`, `GroupCardWords`, `HomeFriendsLine`). At the default text nothing moved. Every phone-size test now ends with `expectNoBrokenWords` (`test/support/reachable.dart`).
  - **With Bold Text on,** a toast's message scrolls instead of losing its last line (`ScrollsWhenTaller` counts the bold text's real height).
  - **Skeletons hold the tallest shape that can land.** Home's skeleton card holds every shape of the friends line, up to four avatars and a two-digit "+N". Crew's skeleton rows hold the widest of the twelve birthday months, in the phone's own wording. Crew's skeleton Invite is the same button as the real one.
  - **Your profile:** once a word of the name field's label or its error line won't fit beside the avatar, the avatar goes over the field, `space-4` above it. The name being typed doesn't count, so what is typed never moves the field (`AppTextField.valueMovesLayout`).
  - **Buttons are the boards' width.** A button keeps room for its loader only when it can load, that is when it has a working label and can be pressed. So Home's Invite, Invite more and Start, Crew's Invite and Invite friends are their label and the board's padding: at 1x, Invite more is 98 pt wide, not 130. With the right width, step 1's note fits one line beside Invite more with up to three friends on the everyday and largest phones. A working button puts its loader over the label once a word won't fit beside it.
  - **Join's main button** carries its working words ("Joining", "Creating The Usuals") from the moment there is something to send, so it is the same height when tapped.
  - **A step's hairline** starts where its words start when the circle goes over them.
- **New shared components,** in `lib/core/widgets/`: `PinnedActionBody` (the setup steps' scroll and pinned button, with toasts above the button on both), `TextAndEnd`, `MeasuredHeight`, `ScrollsWhenTaller`, `AppSectionHeading` and its skeleton, `LoadView`, `GroupCardWords`, `groupInitial`, `FieldValueLine`, and `HeldPlace` and `SkeletonPill`. `RowHairline.lineFor` and `AppAvatarStack.shown` are now public.
- **Sprint 1 files moved or folded into those,** all from this sprint's own first commit and none on `main`. Caleb: these were removed without asking first, which rule 11 asks for. Each one's job moved, nothing was lost:
  - `features/crew/crew_load_view.dart` became `core/widgets/states/load_view.dart`;
  - `features/crew/held_place.dart` and `skeleton_pill.dart` moved to `core/widgets/skeleton/`;
  - `features/crew/crew_layout.dart`: its column is the existing `ContentMargins`, and its heading is `AppSectionHeading`;
  - `features/profile/profile_continue_bar.dart` became `PinnedActionBody`;
  - `features/home/home_providers.dart` went with Home's provider timeout, now that `LoadView` gives up.

Tests, Nov 28, the last run:
- `flutter test`: 962 pass, 9 skipped, each with its reason:
  - the local-stack file;
  - four cases in `crew_landing_test.dart` and four in `home_screen_test.dart` where "The Usuals" takes more than its one line, which no skeleton can know: the smallest phone at 2x, and every phone at 3.1x.
- `flutter test --tags local_stack --run-skipped`: 11 pass.
- `flutter analyze` is clean.
- `check_all.py` is clean over 304 Dart files.
- `selftest.py`: 65 of 65.
- After `supabase db reset`, `supabase test db`: 302 pass.

On the iPhone 17 simulator against the local stack, after the last fixes: Sign in as, Home with a friend in, Crew, Join or start, Your profile and its month wheel. At the default text Home matched `MvpHomeNewJoined` and Crew matched `MvpCrew`, with Invite more, Start and Invite as wide as the boards draw them. At the largest text no word broke, the Owner chip went under its row's words, Done had no underline, and typing "Christopher Bartholomew" left the name field beside the avatar. Earlier on Nov 28 the first Done-when line was walked there: start a group, join it with the typed code, and the new member shows in Crew.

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

**On the live project since Nov 28.** Caleb said yes, and the migration went to Rounds (`jyjgugcyfsbuqwtfzuqo`) with `supabase db push --remote`, after a `--dry-run` that listed only this file and no seed. A second dry run says live is up to date. All five live tables have row-level security on. Supabase's security advisor raises two kinds of warning there, both expected:
- Signed-in people can run four definer functions. Three are the server functions they are meant to call (`start_group`, `join_group`, `group_invite`). `is_group_member` answers only about the caller (`auth.uid()`), and the policies run as the caller, so it has to be callable.
- Leaked-password protection is off. Sign-in with a password is the stand-in until Sprint 4; Sprint 4's real sign-in should look at it.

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

Decided by Caleb on Nov 28, answering the screen builders' questions. Decisions 19 to 22 and 28 change the code; the rest keep what's built:

19. **Home's Start keeps its board colours while it can't be tapped.** Once a friend has joined, step 2's Start is coral with `on-coral`, as `MvpHomeNewJoined` draws it, though it stays disabled until Sprint 2. AppButton gains a "can't tap but keeps its tone's colours" look. Screen readers still hear it as disabled.
20. **The group letter tile skips a leading "The", "A" or "An":** "The Usuals" shows U, as the boards draw it. A name that is only one of those words keeps its first letter.
21. **Motion 23's "light success" haptic is `HapticFeedback.successNotification`:** iPhone's success pattern and Android's confirm. Copy and the switch keep `lightImpact`.
22. **Dates follow the phone's region, with English words.** Birthdays and "Works until" use the order of the phone's English locale: "9 Mar" on a UK phone, "Mar 9" on a US one. A phone set to a language the app doesn't have falls back to US English. This is app-wide, so later screens format dates the same way.
23. **Day and Year keep the number pad** (decision 5). On iPhone there is no Next or Done key there; you tap the next field or Continue.
24. **Motion 15's "fix" half** (a corrected field turning mint with a check) waits for the first form that needs it. Sprint 1 has the shake and the error only.
25. **Motion 13's new-row rise and mint flash after a pull down** wait for a list that changes often, such as events or chat.
26. **Invite to group keeps its spacing:** the Code row sits `space-4` under the callout, and it's 60 points tall so Copy keeps its 44-point tap target.
27. **`CrewGroup.ownerId` and `CrewMember.joinedAt` stay.** Later sprints use them (the host, who joined when).
28. **The phone-size tests also run at about 3.1x text,** iPhone's largest size, on both phones. Anything that clips at 3.1x is fixed in this sprint.
29. **Events and Crew keep their large title pinned in the top bar,** as the boards draw it. Home's large title scrolls. This settles Sprint 0's open question.
30. **Waits that aren't motion are allowed, like the toast lifetimes.** That covers the 300 ms before a skeleton shows (`LoadingTiming.quietFor`), Copy's 1.6 s before it resets (`CopyTiming.copiedFor`) and the 10 s before a load gives up (`LoadingTiming.giveUpAfter`). Each is named once in `lib/core/theme/timing.dart` with its source. This settles Sprint 0's open question.

Decided by Caleb on Nov 28, after the build, for Sprint 2:

31. **On iPhone, a date is picked on one wheel with a column each for month, day and year, and a time on one wheel with hour, minute and AM/PM,** as iPhone's own wheels draw them. The bar above each wheel has ‹ and › for the form's previous and next field, and Done. The date wheel replaces the month-only wheel and the typed Day and Year on iPhone, so decisions 5 and 23 now hold on Android only. Android keeps its own: the month menu and the number pad for a birthday, and the phone's own date and time pickers for an event. Sprint 2 builds both wheels for the event's day and time, and moves Your profile's birthday onto the date wheel. Every later date or time on iPhone uses them too: Find a date's days and time, and Edit profile's birthday.
    - **Your profile:** Month, Day and Year stay three fields, as `MvpProfile` draws them. Tapping any one opens the wheel at that column, and the three fill in as it turns.
    - **The year stays optional:** the Year column starts with a blank "No year" row, as iPhone's Contacts does for a birthday. The Day column holds only the days the month has, with February 29 only when there is no year or it is a leap year. An event's day needs its year.
    - **The columns follow the phone's region,** as dates do (decision 22): month, day, year on a US phone; day, month, year on a UK one.
    - **The time wheel follows the phone's clock setting:** hour, minute and AM/PM, or hours 0 to 23 with no AM/PM on a phone set to 24-hour time. Minutes go one at a time, as iPhone's own wheel does.
    - **The wheels' text stops growing at the larger text sizes,** as iPhone's own wheels do (Caleb, Nov 28). Three columns can't fit at 3.1x otherwise: "September" alone would be wider than the screen. It also ends the month wheel's overlap at the largest text. The fields the wheels fill in still grow with the text.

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

Decided while fixing the final design check, within the rules. Each share is named once in `lib/core/theme/component_amounts.dart`:
- **At 3.1x, what doesn't fit gives way.** No board draws these cases.
  - A one-word title or tab label shrinks to fit on one line. A broken word ("Cre / w") is worse than a few points smaller.
  - A row's trailing part goes under its words past half the width (`rowEndMaxShare`).
  - A toast's action goes under its message past a third (`toastActionMaxShare`), about where Flutter's SnackBar moves its own.
  - The setup steps' button scrolls with the content past three quarters of the room (`pinnedActionMaxShare`). At 1x and 2x it stays pinned, above the keyboard too.
- **Two 3.1x cases on the smallest phone can't be shown whole, by any layout.** Their tests check that the button scrolls into view, top and bottom, and takes a tap:
  - "Create" with a 40-character name is 560 pt tall in a 504 pt screen.
  - With the keyboard up, the room above it is 204 pt.
- **A skeleton draws a fixed heading as a block,** as `MvpHomeLoading` does. Crew's "Members" did show the real word before; Home's "Get started" was already a block.
- **Crew's skeleton rows hold the size of a real member row:** "You", born on the 28th of each month in turn, in the phone's own wording, so each skeleton row is as tall as the tallest a non-owner row can be.
- **A first load answered after the 10-second give-up still shows.** Crew and Invite already behaved this way; Home now does too, through the shared `LoadView`.
- **Crew's just-you empty state uses `MvpCrewSolo`'s spacing:** no space above, `space-6` below. The EmptyState README says `space-8` above and below. The board is the screen, so it wins here. A question for the design docs: which should win?

Decided while fixing the size sweeps, within the rules:
- **A button keeps room for its loader only if it can load:** it has a working label and can be pressed. The Button README's "width does not change" is about a button that loads. Buttons that never load are as wide as the boards draw them, their label and padding. A button given `loading` without a working label fails an assert, and the section's small Retry passes "Retry" as its working label, so it keeps its width too.
- **A working button's loader goes over its label,** centred, once a word of the label won't fit beside it.
- **Join's button holds its working words while it rests,** hidden, from the moment there is something to send, so its height doesn't change when it is tapped.
- **The name being typed doesn't decide where Your profile's avatar goes.** It scrolls sideways in its one line and never breaks, and counting it moved the field under the person's fingers while they typed. The label and the error line still decide.
- **Home's skeleton assumes a group of fewer than a hundred:** it holds a two-digit "+N" as its widest friends line. In Roboto every figure is the same width, so "+99" stands for any two-digit count.
- **One word can still break:** "Wednesday" in "Create Wednesday Night Mario Kart Champions WWW" on the smallest phone at 3.1x. The word is 272.6 pt and the button has 232 pt for its words, so no layout can keep it whole. The tests exempt that one case by name.

New wording, approved with them:

- Join card note: "Type the code a friend sent you." It replaces the board's link and QR line, and the QR button is left out.
- Invite to group: "Anyone with the code joins The Usuals."
- Home step 1 note: "Send them the group code."
- An expired code: "That code has expired. Ask for a new one." A mistyped code keeps the board's line.
- The share message: "Join The Usuals on Rounds with the code K7Q2XM." The app name comes from the app config.
- A failed pull down: "Couldn't refresh. Check your connection and pull again."

Motions, as restated and agreed: Motion 23 plays once, on the first Home after starting or joining a group, with the board's toast "You're in The Usuals" for both. The kit tiles these screens show are built with them: Motion 12 · Copy invite link (Copy turns to Copied), Motion 13 · Pull to refresh, and Motion 15 · Field error + fix (a bad code shakes once). The skeleton stays static until Home's loading board in Sprint 2.

## Names added or changed

- **Server functions,** added to `docs/names.json`: `is_group_member`, `start_group`, `join_group`, `group_invite`, `new_invite_code` and `enforce_max_length`.
- **Tables:** none new to the list. `profiles`, `groups`, `memberships` and `group_invites` were already listed.
- **Routes** (`lib/core/navigation/app_routes.dart`): `/setup`, `/profile`, `/profile/join`, `/join` and `/crew/invite`.
- **`app_config` keys:** `display_name_max_length` and `group_name_max_length`.

## Known bugs and rough edges

Measured on Nov 28 in the phone-size tests' font (Roboto), on the three phones (320, 390 and 430 pt), plain and with Bold Text. iPhone's own font wasn't measured; the simulator showed none of these as worse.

**Where a skeleton and what lands differ.** A skeleton can't know the group's name, who owns it or the names of the friends in it, so these move when the group lands:
- **Home's steps land taller than their skeleton** (130 pt for the two) where step 1's note takes more lines. At 1x: on 320, 148 to 184 for every friend count (+18 to +54); on 390 and 430, 148 with four or more friends (+18). At 2x and 3.1x the buttons go under the words and the steps are taller again. Their top keeps its place; only what is under them moves down.
- **"The Usuals" takes two lines where the skeleton holds one,** so the card lands taller: Home's by 42 pt at 320 2x, 74 at 320 3.1x, 78 at 390 3.1x and 22 at 430 3.1x (seven members). Crew's by 10 to 96 pt at the same sizes, more for just you. The tests skip these eight cases by name.
- **The owner's own row lands taller than a skeleton row,** its Owner chip going under its words: 132 against 96 at 320 2x, 250 against 196 at 320 3.1x, 196 against 140 at 430 3.1x. With Bold Text also at 390 (132 against 96 at 2x, 250 against 196 at 3.1x).
- **Some member rows land shorter than a skeleton row,** so the list moves up: at 390 3.1x a birthday that fits one line (Jan, Feb, Apr, Jul and Oct on the 28th, every month on the 9th) lands 140 against 196.
- **Home's skeleton card is taller than a short card** when "Us" lands with few friends in, so Home's steps move up: by 7 to 19 pt at 1x and up to 84 pt at 3.1x.
- **Crew's seven-member card lands 33 pt shorter than its skeleton at a few in-between widths** (330 pt, and 350 pt with Bold Text, at 1x): the skeleton holds "Just you so far", wider than "7 members", so Invite goes under the held words but fits beside the real ones.
- **The skeletons assume every figure is one width** (a "+99" and a 28th): true in Roboto, not measured in iPhone's font.

**One word can still break:** "Wednesday" in "Create Wednesday Night Mario Kart Champions WWW", Join's button on the smallest phone at 3.1x. It is 272.6 pt and the button has 232 for its words, so no layout can keep it whole.

**Other rough edges:**
- **The setup button's move between pinned and scrolling takes one frame.** It is measured after a layout, then moved. For that one frame the pinned button keeps at most its share of the room, so the fields keep theirs. It only happens at the largest sizes.
- **Your profile's field can still move once after a refused name** at the largest text on the smallest phone: the first letter typed clears the refused line, and the field goes back beside the avatar. What is typed never moves it.
- **The month wheel at the largest text** draws its far rows squashed, and "March" and "May" overlap at its bottom edge. The picked row and its neighbours are clear. Sprint 2 replaces this wheel on iPhone (decision 31).
- **Step notes take more lines on the smallest phone** now that Invite more is the board's width and sits beside them: "Jordan, Alex and Riley are in." takes two lines in 100 pt at 320 1x, where it took one under the button. No board is drawn at 320.
- **Crew's small Invite is 2 pt wider than the boards:** they draw a 16 pt plus, and the app uses `icon-sm` (18). 16 isn't a token. A question for the design system.
- **`ErrorSectionRow`,** a section's failed load, isn't on any screen yet. At 2x and 3.1x its words break beside Retry. Give it `TextAndEnd` when a screen first uses it.
- **`TextAndEnd` has grown eight options** (from the end part's share to the hairline along its top). Before a ninth, move the button face's centring and the hairline into small widgets of their own.
- **Not checked on a real iPhone yet:** whether a phone with English (US) as its language and the UK as its region reports `en_GB`. Step 8 below checks it.
- **No limit on wrong code guesses** (decision 13). Sprint 4 adds one before friends get the build.
- **A group's owner can't be deleted** while ownership transfer doesn't exist: `groups.owner_id` has no on-delete action. Sprint 4 removes the test people from the live project, and a test person who owns a group will block that. Remove their groups first.
- **Supabase's own `supabase_functions.http_request`** (database webhooks, outside our migrations) has the same temporary-schema weakness. It needs a direct database login, which no app user has, and webhooks aren't used.
- **Not tested by the suite:**
  - Two members asking for the invite at the same moment. It was checked once by hand: the second caller waits on the lock and gets the same code.
  - One person starting and joining at the same moment.

## Done-when checks

| Done when | Result | How it was checked |
| --- | --- | --- |
| One test person starts a group. A second, on another phone, joins with the typed code and shows in the first one's Crew list after a pull down | Passed in tests and on the iPhone simulator; **not run on real phones** | Walked on the iPhone 17 simulator against the local stack on Nov 28: start, join with the typed code, the new member in Crew. Against the local stack, through the real repositories and the real PostgREST: `test/local_stack/crew_flow_local_stack_test.dart`. Sam saves his profile, starts The Usuals or keeps his, and gets the invite. Jordan joins with the code in lower case with spaces. Sam's crew read, the one a pull down makes, has Jordan's first name and birthday. Also `supabase/tests/crew_flow_test.sql` (13), and on fakes `test/features/crew/crew_screen_test.dart` "a pull down shows a friend who joined since" and `test/features/home/home_screen_test.dart` "a pull down picks up a friend who joined on another phone". Two phones: steps 1 to 4 below |
| A brand-new test person is walked through Your profile, then Join or start a group, and lands on Home | Passed in tests; **not run on real phones** | `test/core/setup/brand_new_walk_test.dart` types and taps through the real screens: joining with a typed code, on an everyday phone and on the smallest and largest phones at 3.1x text (decision 28), then on to Crew, and starting a group. Also `test/core/navigation/setup_flow_test.dart` "a brand-new person goes Your profile, then Join or start, then Home", and each screen's own tests. Phones: steps 1, 3 and 7 |
| An expired or mistyped code says so plainly | Passed in tests; **not run on real phones** | `test/features/join/bad_code_lines_test.dart`: each line under the code field, read whole and heard by a screen reader, on both phone sizes at 1x and 3.1x. Also `join_or_start_screen_test.dart` "MvpGroupBadCode: a mistyped code says so…" and "an expired code gets the approved line". The server side: `supabase/tests/join_group_test.sql` (RD004, RD005), `supabase_crew_repository_test.dart` (code to problem), and the local-stack test's mistyped code. Phones: step 3 (mistyped), and step 5 (expired, local stack only) |
| Tests prove a test person outside the group can read nothing from the four tables | Passed | `supabase/tests/crew_access_test.sql` (95): Alex in no group, Riley in another group, Morgan who left, Taylor with no profile, and signed out. The local-stack test proves it again through PostgREST, as Alex and signed out. No phone step: nothing on a phone could show it |
| Share opens the share sheet with the code in the message | Passed in tests; **not run on real phones** | `test/features/crew/invite_screen_test.dart` "Share opens the share sheet with the approved message, the code in it". `test/core/share/share_plus_sheet_test.dart`: the text reaches `share_plus`'s channel, and `SharePlusSheet` is what features share through. The phone's own sheet: steps 2 and 6 |

The last run, on Nov 28, after the third round of size fixes:
- `flutter test`: 962 passed, 9 skipped, 0 failed. The skips are the local-stack file, skipped as one, and the eight "The Usuals" cases in "Tests" above.
- `flutter test --tags local_stack --run-skipped`: 11 passed.
- `supabase db reset`, then `supabase test db`: 302 passed.
- `flutter analyze`: no issues. `check_all.py`: clean over 304 Dart files. `selftest.py`: 65 of 65.

**Running the local-stack test.** It talks to the local stack, so a plain `flutter test` and CI skip it (`dart_test.yaml`). Run it with `flutter test --tags local_stack --run-skipped`, or `flutter test -P local_stack`. A tag listed under `exclude_tags` couldn't be asked for again with `--tags`, so the tag is skipped instead. The test leaves its rows behind. `supabase test db` expects a freshly reset database and fails on them, and on anything left from hand testing. So run `supabase db reset && supabase test db` first, then the local-stack test.

### Steps on real phones

**Before the phones:**
- Run the checks above in that order, then `supabase db reset` once more, so all seven test people start with no profile and no group.
- Decisions 19 to 22 and 28 are in the code. The boards draw The Usuals' tile as U, Start in its colours, and US dates; the success haptic and a UK phone's date order are checked in steps 1 and 8.

**Setup:**
- Phone A is the iPhone and Phone B the Android phone, so each platform's month picker and share sheet get tried.
- **Against the local stack:**
  - Both phones go on the Mac's Wi-Fi. `ipconfig getifaddr en0` gives the Mac's address; a phone can't reach `127.0.0.1`.
  - Make a git-ignored `.env.json` holding `SUPABASE_URL` (`http://<that address>:54321`), `SUPABASE_PUBLISHABLE_KEY` (from `supabase status`) and `TEST_PEOPLE_PASSWORD` (`test-person-local`).
  - On the iPhone, allow Local Network when asked. If you miss the prompt, it's in Settings > Privacy & Security > Local Network.
- **Against the live project:** Sprint 1's migration is on it since Nov 28.
  - Use `--dart-define-from-file=.env.live.json`.
  - The live project can't be reset, so each test person can be walked through setup only once there. For a second run, use Casey, Morgan and Taylor in place of Sam, Jordan and Riley.
  - Step 5 needs the local stack.
- Run `/Volumes/Coding/Code/flutter/bin/flutter run --dart-define-from-file=<.env.json or .env.live.json> -d <device>`. Use `--profile` on the iPhone, so the app opens again from the home screen.

**In this order:**

1. **Sam starts a group (Phone A).**
   1. Sign in as Sam. Your profile opens: step 1 of 2, no back arrow, no tab bar.
   2. Type Sam, pick a month on the wheel, type the day, and leave Year empty. Tap Continue.
   3. Join or start a group slides in: step 2 of 2, with a back arrow to Your profile.
   4. Type The Usuals under Start a new group. The button reads Create The Usuals. Tap it.
   5. Home fades in, its blocks rise, the tab bar slides up, and "You're in The Usuals" lands with the phone's success haptic. Start, under step 2, is in `fill` and can't be tapped.
   6. Crew shows The Usuals with "Just you so far" under the name, your row with the Owner chip, and the just-you message.
2. **Share from the iPhone (Phone A).**
   1. On Crew, tap Invite. The Code row shows six characters, and "Works until" gives the date 7 days from now.
   2. Tap Share. The iPhone's own share sheet opens. Pick Messages or Notes: the message reads "Join The Usuals on Rounds with the code …", with the code on screen.
   3. Send it to yourself, or write the code down.
   4. Tap Copy. It turns to Copied, then back.
3. **Jordan mistypes, then joins (Phone B).**
   1. Sign in as Jordan. Fill in Your profile, with the month from the menu and a year this time. Tap Continue.
   2. Under Join a group, type Sam's code with one character changed, and tap Join group. The field shakes once, and "That code didn't work. Check it with whoever sent it." shows under it. The code stays in the field.
   3. Fix it, typing it in lower case with a space in the middle. Tap Join group.
   4. Home: "You're in The Usuals". Crew shows you first, then Sam with Owner.
4. **Sam sees Jordan after a pull down (Phone A).**
   1. On Crew, pull down. The circles gather, then Jordan shows with his birthday month and day, and no year. The card says 2 members.
   2. On Home, pull down. Step 1 ticks and reads Invite more, and Start turns coral (it still can't be tapped).
5. **An expired code (local stack only, Phone B).**
   1. On the Mac, run this. It ends every invite now live on the local stack:
      `docker exec supabase_db_Rounds psql -U postgres -c "update public.group_invites set created_at = now() - interval '8 days', expires_at = now() - interval '1 day' where revoked_at is null;"`
   2. On Phone B, sign out (tap your initial, then Sign out) and sign in as Alex. Fill in Your profile.
   3. Type the old code and tap Join group. "That code has expired. Ask for a new one." shows under the field.
   4. On Phone A, go back to Crew and open Invite again. It shows a new code, and "Works until" moves on.
   5. Alex types the new code and joins. After a pull down, Sam's Crew shows 3 members.
6. **Share from Android (Phone B).** On Crew, tap Invite, then Share. Android's own chooser opens. Pick Messages or Keep: the message carries the group's code as it shows on screen.
7. **The largest text (the smaller phone).**
   1. Set the largest text size. On iPhone that's Larger Accessibility Sizes at max; on Android, Font size at max.
   2. Sign in as Riley and walk through Your profile, then Join with the current code, to Home. Then open Crew, and Invite to group.
   3. Look for cut-off words, "…" and overlaps. Check that every button can be reached and tapped.
   4. On Join, type a long group name: once Create {name} is too tall to pin, it scrolls after the cards instead, and can still be scrolled to and tapped.
8. **The phone's region (either phone).**
   1. Set the language to English (US) and the region to the United Kingdom. On iPhone that's Settings > General > Language & Region; on Android, Languages and the region setting.
   2. Open the app again. On Crew, birthdays read "Birthday 10 Jan" style, and Invite reads "Works until Sat 5 Dec." style (decision 22).
   3. If they still read "Jan 10", the phone isn't telling the app its region: note it for the next sprint.
   4. Set the region back.

The Done-when line about reading nothing from outside the group has no phone step. Only the database tests and the local-stack test can show it.

## Where work resumes

On `sprint-1/crew-invites`, in this order:

1. Caleb reviews and merges the pull request.
2. Caleb runs "Steps on real phones" above, on the local stack or the live project, and marks the sprint done if they pass.
3. Anything the phones turn up is fixed on a new `sprint-1/<topic>` branch before Sprint 2 starts.

## Where the next sprint picks up

Sprint 2 · Events and RSVP, once Caleb marks Sprint 1 done. Its first three tasks:

1. Restate Sprint 2's entry (`/sprint 2`): Create event, the Events tab, Event detail, Edit and Home's Up next, with its "Not yet" line. Ask Caleb the open questions first, as Sprint 1 did.
2. The `events` and `rsvps` migration through `/migration`: row-level security, policies and access tests as the seven test people, times stored as exact moments, and both tables already in `docs/names.json`.
3. The groundwork: an events repository behind an interface, the clock and time zone behind interfaces for the Eastern-against-Central test, the `animations` package for Motion 14, and iPhone's date and time wheels (decision 31) as shared components. The event's day and time use them, and Your profile's birthday moves onto the date wheel on iPhone, with tests at 1x, 2x and 3.1x.
