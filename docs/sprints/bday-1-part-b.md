# Birthday piece 1 · Part B · Friends before the day

Built Dec 18, 2026 on `bday-1/plan`, from `docs/sprints/bday-1-plan.md`, Part B, on Part G's head `ff2853c`. No pull request of its own: the join (`bday-1/card-join`) merges it with C, D and E into "Birthday 1 · The card".

The close folds this note into `docs/sprints/bday-1.md`.

## What was built

- **Builds 5, the Crew tab** (`V2BdayCrew`): `crew_birthday_card.dart` takes the open plan; its tile gains the gift mark beside the date and reads "Sign the card" (coral ink) until you have signed, then the countdown again (plan decision 8). `crew_birthdays.dart` finds each tile's plan (same person, plan's birthday the tile's day, not your own) and pushes the plan from the Crew tab instead of the profile. The strip re-reads on resume and at the day's turn.
- **Builds 6, a friend's profile** (`V2BdayMember`): `plan/member_birthday_plan.dart` puts "Open the birthday plan" and "Jordan can't see the plan." under the birthday card while a plan is open, through the 7 days after. `member_birthday_card.dart` gains `planned` (the date tile's birthday look) and `footer`.
- **Builds 7, Home** (`V2BdayHome`, `V2BdayHomeLast`): `home_heads_up_card.dart` and `home_last_call_card.dart` on a shared frame (`home_birthday_card_frame.dart`); the signers' faces in `birthday_signer_faces.dart`. Coming up's birthday row leaves out anyone with a heads-up, last call or on-the-day card (`planned_birthdays.dart`, read in `home_plans.dart`).
- **Builds 8 and 20, the plan page** (`V2BdayPlan`, `V2BdayPlanAfter`): `plan/birthday_plan_screen.dart` (load, gone and failed states, re-read on resume) and `plan/birthday_plan_page.dart` (header, who-sees note before, after-the-day note after); `plan/group_card_row.dart` fills G's stub and opens signing. Motion 10 in and out (the app's push page). Its words in `plan/birthday_plan_words.dart`.
- **Builds 18, Home on the day** (`V2BdayHomeToday`): `home_friend_today_card.dart`, with "Say happy birthday" opening the crew chat.
- **Push targets and bell rows:** heads-up and last call open the plan (Home when the push has no plan id); on-the-day opens the crew chat (Home without a group). Their bell rows are read, worded and opened (`inbox_row_reader.dart`, `inbox_words.dart`, `inbox_item.dart` gains `planId`). The card push keeps no bell row (D's).
- **Route:** `AppRoutes.birthdayPlan` registered under Home, under Crew, and nested under the member page (back reads the person's name).
- **The speech bubble icon** `chat_say.svg` (`AppIcons.chatSay`), committed first for B and D.

New goldens, light and dark, at 390 wide and at 320 wide with the largest text: `bday_home_heads_up`, `bday_home_last_call`, `bday_home_today`, `bday_plan`, `bday_plan_after` (20 files under `test/features/birthday/friends/goldens/`). No existing golden changes; the board shots test passes unchanged.

## What was left out, and why

- **The sign route under the plan page.** C's `birthdaySignRoute()` lives on C's branch; the join adds it (For the other parts).
- **The Crew strip on the card push, the envelope, Your cards:** D's and E's.
- **The pushes themselves and their words on the phone's lock screen:** A's.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **B1:** words the boards don't draw: Home's line once you've signed ("You signed the card. Jordan can't see any of it."), the Group card row's lines (signed, not signed, sent, sent and opened, no card), the no-card note after the day, the three bell rows, and the plan's gone and couldn't-load states.
- **B2:** "how far off" uses whole weeks from 7 days ("in 2 weeks"), days below that ("in 3 days", "tomorrow", "today"). The member card's own line keeps its existing countdown ("in 14 days"), as before.
- **B3:** the gift mark uses the existing `gift.svg` (stroke 2; the board's is 2.2). The profile button's icon is `iconSm` (18), as `AppButton` draws every icon; the board's is 16. The profile's date tile uses the existing birthday look.
- **B4:** at most 5 signers' faces on the last call card.
- **B5:** the plan page reads "after the day" once the card has gone or the day has passed; the last day it stays open is the birthday plus the plan's closing gap.
- **B6:** the Group card row always opens signing; C's screen decides what it shows once signed or sent.
- **B7:** pages pushed from Home (plan, sign) stack on Home; from the profile, the plan nests under the member page so back reads the person's name.
- **B8:** Coming up leaves out anyone with a heads-up, last-call or on-the-day card.
- **B9:** the Crew strip and the plan page re-read on resume and at the day's turn.

## Names added or changed

No table, server function or push kind. In code: `BirthdayPlanAmounts` (`lib/core/theme/birthday_plan_amounts.dart`), `AppIcons.chatSay`, `BirthdayPlanBack`, `plannedBirthdayPeopleProvider`, `InboxItem.planId`, and the `birthdayPlan*`, `birthdayGroupCard*`, `birthdayHome*`, `birthdayCrewPlan*` and `inboxBirthday*` strings.

## For the other parts

- **The join:** in `lib/core/navigation/app_tabs.dart`, `_birthdayPlanPage` registers the plan route with no children. Add C's sign route under it: `routes: [birthdaySignRoute()]` (from `lib/features/birthday/sign/birthday_sign_route.dart`), as C's note asks.
- **Shared files touched outside what B owns:** `lib/core/theme/theme.dart` (one export line), `lib/core/widgets/icons/app_icons.dart` (`chatSay`, commit `b4617c1`, also merged by D), `lib/core/navigation/app_tabs.dart`, `lib/core/pushes/push_target.dart`, `lib/features/home/home_plans.dart` (Coming up exclusion), `lib/features/member/member_birthday_card.dart`, `lib/l10n/app_en.arb` and its generated files. E's cake icon commit `e8f7cbe` is merged here as E asked.
- **A:** the bell rows read `actor_name`, `plan_id` (heads-up, last call) and `group_id` (on the day) from the row's data, as A confirmed.
- **C:** after signing, invalidating `birthdayPlanProvider`, `openBirthdayPlansProvider` and `homeBirthdaysProvider` refreshes B's plan page, Crew tile and Home card.

## Known bugs and rough edges

None known. Checked on the fake only; nothing ran against the server.

## Done-when checks

- **3** (Crew tile, profile button, Home card open the plan, light and dark): passed for B's boards, by `friends_before_the_day_test.dart` (each opens the plan, back goes where it came from) and the goldens; the Crew and profile looks by the app tests and review against the boards (no separate golden).
- **5** (Home, the day before): passed for Home, on the fake: only a friend who hasn't signed sees the last call card. The push is A's.
- **11** (Home on the day): passed for Home, on the fake: opened time appears once opened, only the first sentence before, nothing with no card; Say happy birthday opens crew chat. The push is A's.
- **12** (plan after the day): passed for the plan, on the fake: it opens from the profile in the 7 days after as `V2BdayPlanAfter`, and the profile button goes once it closes. Your cards is E's.

## Phone steps

Need A's server (or the joined branch on staging).

1. Sign in as a friend in a group where someone's birthday is under 14 days off. Home shows "Jordan's birthday" with the date line and Open the birthday plan; Coming up doesn't list Jordan's birthday.
2. Tap Open the birthday plan. The page shows the day, how far off, "Everyone in <group> can see this page except Jordan." and the Group card row. Back returns to Home.
3. On Crew, Jordan's tile has the gift mark and "Sign the card"; tap it, the plan opens, back returns to Crew.
4. Open Jordan's profile: Open the birthday plan and "Jordan can't see the plan."; back from the plan reads "Jordan".
5. The day before, without signing: Home shows "Jordan's card goes out tomorrow" with faces and Sign the card.
6. On the day: Home shows Today, Say happy birthday opens the crew chat.
7. Tap each of the three pushes and bell rows: the heads-up and last call open the plan; on the day opens the crew chat.
8. Repeat 1 to 4 in dark mode and at the largest text size.

## Checks

- `flutter analyze lib test`: no issues.
- `python3 scripts/check_all.py`: clean (names, refs, Dart, release guards, push words, 200 board shots, 9 tour stops).
- `flutter test test/features/birthday/friends`: 46 passed (15 app, 10 pushes and rows, 21 goldens and overflow).
- `flutter test test/features/birthday test/features/inbox test/core test/features/crew test/features/member test/features/home`: 2086 passed.
- `flutter test test/board_shots/board_shots_test.dart`: 400 passed, no golden changed.
- Database tests: not run, no schema change.
