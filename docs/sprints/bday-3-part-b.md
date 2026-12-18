# Birthday piece 3 · Part B · Screens

Built Dec 18, 2026 on `bday-3/screens`, cut from Part A's first commit `545f17d`, from `docs/sprints/bday-3-plan.md`, Part B. No pull request of its own: the join brings it into `dev` in "Birthday 3 · The gift chip-in".

The close folds this note into `docs/sprints/bday-3.md`.

## What was built

All in `lib/features/birthday/chip_in/` (outside `data/`), on Part A's `ChipInRepository`.

- **Builds 1 and 7, the plan's row** (`chip_in_row.dart`, on `V2BdayPlan`): Gift chip-in, "Start a chip-in" until someone does, then "Stand mixer · $140 of $220 · Jordan's organising" with the bar, before and after the day. "You're organising" when it's yours. Its line in `plan_rows.dart` follows the Group card row.
- **Builds 2, Start a chip-in** (`chip_in_form_screen.dart`, `chip_in_form_page.dart`, `chip_in_form_route.dart`, on `V2BdayChipInNew`): The gift, "Link, if there is one", Target and the organiser line, with Start the chip-in pinned at the bottom. A second start on the same plan is refused: the first one opens, with "Someone has just started one. Here it is." The same form changes the gift, link and target for the organiser, with Cancel the chip-in under it (Decided 6).
- **Builds 3, the chip-in** (`chip_in_screen.dart`, `chip_in_page.dart`, `chip_in_share_tile.dart`, on `V2BdayChipIn`): the gift, "Jordan's organising · example.com" (a tap opens the link), the amount in, "of $220 · $80 to go", the bar, "Who's in · 5" with each person's tile, the private line, and Chip in.
- **Builds 4 and 5, chipping in** (`chip_in_pay_sheet.dart`, `chip_in_pay_body.dart`, on `V2BdayChipInPay`): "Chip in for the stand mixer", "Pay Jordan, then mark it paid.", Your amount, money-1's pay way tiles with the amount filled in (Zelle copies the handle), and Mark as paid, which plays Motion 6. When the sheet closes the chip-in reads again and Motion 33 plays: the bar grows, the amount, line and heading cross-fade, and your tile rises (`chip_in_motion.dart`). The organiser gets the same sheet without pay links.
- **Decided 4 and 5:** an organiser with no pay links reads "Jordan hasn't added a way to be paid yet." in the sheet, and Mark as paid still works; the organiser sees "Add your pay links so friends can pay you." on the chip-in. Over the target the bar stays full and the line reads "of $220".
- **Strings:** 59 `chipIn…` strings at the end of `lib/l10n/app_en.arb`.
- **Tests** in `test/features/birthday/chip_in/`: the flows (`chip_in_screens_test.dart`), the smallest phone at the largest text and Reduce Motion (`chip_in_small_phone_test.dart`), and goldens (`chip_in_golden_test.dart`): the row, Start, the chip-in and the pay sheet, light and dark, usual and largest text.

## What was left out, and why

- **The route in the app.** `app_tabs.dart` isn't this part's: `chipInRoute()` waits for the join to nest it (below).
- **Board shots** of the three boards and their `docs/built-boards.json` rows: the join's, as in `bday-1`.
- **Builds 6 and 8** are Part A's and Part C's.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb.

- **B1: Start a chip-in is a full screen that rises,** with Cancel in its top bar, as `V2BdayChipInNew` draws it, though Builds 2 calls it a sheet.
- **B2: the amounts are labelled fields** ("Target", "Your amount") as the boards draw them, with `ExpenseAmount`'s rules (typing, cents, the cap), not money-1's centred `ExpenseAmountField` (Decided 2).
- **B3: "Add your pay links" opens Edit profile,** where pay links are changed once you're set up (Decided 4 says "Pay links").
- **B4: the Venmo note is "Gift chip-in",** not the gift or the person's name, since a Venmo note can be public.
- **B5: the gift is lower-cased after "the"** in "Chip in for the stand mixer", unless its second letter is a capital (an iPad stays an iPad).
- **B6: the organiser line opens the gift's link** when there is one; there is no separate link button.
- **B7: the organiser changes or cancels from a pencil in the top bar,** which opens the form. Cancel the chip-in is a red row under it that asks first; once someone else has marked paid the row is replaced by "Friends have chipped in, so it can't be cancelled now."
- **B8: after Mark as paid the sheet shows Done and Undo.** Undo puts back the amount you had before (or takes you out).
- **B9: once you're in,** Chip in reads "Change your part", and the sheet has "Take back your $30".
- **B10: with nobody in yet,** "Who's in · 0" has the line "Nobody has chipped in yet."
- **B11: the row that couldn't be read** reads "Couldn't load the chip-in. Tap to try again."
- **B12: Motion 33 plays when the sheet closes,** on the chip-in read again, so it plays behind the sheet's own Motion 6 rather than under it.
- **B13: `chip_in_route.dart` keeps its own copy of the tab-root rule** (`birthdayTabRoot` is on `bday-1`'s branches, not on this one); the join can point it at `birthdayTabRoot`.

## Names added or changed

None in `docs/names.json`: no table or server function.

## For the other parts

The join, once `bday-1`'s card (in `dev` now) and `bday-2` are in:

1. **Nest the route:** add `chipInRoute()` (`lib/features/birthday/chip_in/chip_in_route.dart`) to `_birthdayPlanPage`'s `routes` in `lib/core/navigation/app_tabs.dart`, beside `birthdaySignRoute()` and `bday-2`'s `birthdayWishlistRoute()`.
2. **`plan_rows.dart`:** keep Group card, then `bday-2`'s Wishlist, then Gift chip-in; `test/features/birthday/birthday_seams_test.dart` then expects 3 rows (`bday-2` and this branch each set it to 2).
3. **`app_en.arb`:** both pieces append at the end; keep both and run `flutter gen-l10n`.
4. **`test/support/app_harness.dart`** gains `chipIns:` (a `FakeChipInRepository` by default) in `pumpApp` and `appOnFakes`.
5. **The plan page's goldens and board shots** (`V2BdayPlan`, `V2BdayPlanAfter`) gain the Gift chip-in row; make them again, and list them under "Look changes".
6. **Board shots** for `V2BdayChipInNew`, `V2BdayChipIn`, `V2BdayChipInPay` and their dark twins, with their `built-boards.json` rows.
7. Optionally point `chip_in_route.dart`'s `_tabRoot` at `birthdayTabRoot` (B13).

No file in `lib/features/event_pay/` or the expense form changed.

## Known bugs and rough edges

- The pay way tiles read "Opens Venmo with $0.00 filled in" until an amount is typed: that's money-1's tile, unchanged.
- Motion 33's timing was checked in tests and on goldens, not on a phone.

## Done-when checks

1. Starting matches `V2BdayChipInNew`; a second start shows the first: **passed** (screens test, goldens).
2. The chip-in and chipping in, light and dark; pay links open with the amount; Mark as paid plays Motion 6 then Motion 33; the total counts only what is marked paid: **passed** in the screens test and goldens; the look against the boards is for the join's board shots and design check.
3. Access tests: Part A's.
4. Nothing on the Money tab or in costs: **passed** for the screens (a test that no chip-in file reads money's repository or tables); the server side is Part A's.
5. The row before and after the day: **passed** (screens test).
6. The wish mark: Part C's.
7. The largest text on a small phone: **passed** for this part's screens (small-phone test); goldens in; analyze and `check_all` pass (below).

## Phone steps

For the join's pull request, on the local stack:

The seeded chip-in is Sam's (Part A's A8), so its amounts may differ from the boards'.

1. Sign in as Caleb. Open Priya's birthday plan from Crew. The Gift chip-in row reads "<gift> · $<in> of $<target> · Sam's organising" with a bar.
2. Tap it. Tap Chip in, type 30, tap Pay with Venmo: Venmo opens with $30.00. Come back and tap Mark as paid: the check plays, then Done. The amount goes up by $30, the bar grows, and your tile rises in.
3. Tap Change your part, then Take back your $30: the total goes back.
4. Turn on Reduce Motion and chip in again: the numbers cross-fade, nothing slides.
5. Sign in as Sam. The chip-in has the pencil; change the target and save: the line under the amount follows. In the form, Cancel the chip-in is replaced by "Friends have chipped in, so it can't be cancelled now."

## Checks

- `python3 scripts/check_all.py`: clean (names, refs, Dart 2086 files, release guards, push words, 200 board shots, 9 tour stops).
- `flutter analyze`: no issues.
- `flutter test test/features/birthday test/app_test.dart`: 115 passed, including this part's 73 in `chip_in/`.
- `flutter test test/board_shots/board_shots_test.dart`: 400 passed (no golden changes on this branch).
- Database tests: none in this part.
