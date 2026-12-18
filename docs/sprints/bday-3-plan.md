# Birthday piece 3 · The gift chip-in · the plan

**Approved by Caleb on Dec 17, 2026** ("approved" in the thread "Plan the Birthday autopilot build", 12:09 AM Central), with the Decided list as written.

Written on Dec 16, 2026 (about 7 PM Central), in the thread "Plan the Birthday autopilot build", beside `bday-1-plan.md` and `bday-2-plan.md`, from the same sources: the approved deep dive, the canvas **Rounds · Birthdays** at version `1797467484-3a8d`, the set 7 build notes (approved Dec 6), Sprint 23 in `docs/plan/sprint-plan.md`, and `dev` at `1df9281` (money-1's pay sheet and amount field are there). No changes asked for since Dec 6 touch the chip-in, except the deep dive's "the chip-in never shows on the Money tab".

**What it depends on.**

- **`bday-1`'s server part merged into `dev`**, for the plan table. Then it can be built at the same time as `bday-1`'s screens and `bday-2`.
- **`bday-1`'s plan page**, for its row, as `bday-2` (same handling: build against `bday-1`'s groundwork, the join waits for `bday-1`'s card pull request).
- **`bday-2` merged, for Part C only** (the chip-in's mark on a wish). Parts A and B don't wait for it.
- **No open pull request** otherwise.

## The piece

**Goal:** during a birthday plan, one friend starts a chip-in for one gift with a target. Friends choose their own amount, pay the organiser through the organiser's pay links, and mark it paid; everyone in the plan sees who's in and what's left. Rounds never moves the money, and the birthday person never sees it.

**Needs first:**

1. This plan approved. Approving it says yes to the "Design:" index change that moves `V2BdayChipInNew`, `V2BdayChipIn`, `V2BdayChipInPay`, Motion 6 and Motion 33 under "Birthday piece 3 · The gift chip-in" (the boards are already in `design/`), and to the spec rows for the two new tables.
2. `bday-1`'s server pull request merged into `dev`.

**Screens:**

| Screen | Board |
| --- | --- |
| Start a chip-in | `V2BdayChipInNew` (Dec 6) |
| Gift chip-in | `V2BdayChipIn` (Dec 6) |
| Chip in | `V2BdayChipInPay` (Dec 6) |
| The plan's Gift chip-in row | `V2BdayPlan`, `V2BdayPlanAfter` |
| A wish that is the chip-in's gift | `V2BdayWish` ("The group's chip-in") |

**Builds**

1. **One chip-in per plan.** The plan's Gift chip-in row reads "Start a chip-in" until someone does; whoever starts it is the organiser (Dec 6).
2. **Start a chip-in** (`V2BdayChipInNew`, a sheet): The gift, "Link, if there is one", Target, and "You're the organiser. Friends pay you with your pay links, and you buy the gift. Rounds never moves the money. Priya can't see this." Start the chip-in.
3. **The chip-in** (`V2BdayChipIn`): the gift, "Jordan's organising · example.com", the amount in so far "of $220 · $80 to go", "Who's in · 5" with each person's amount, "Priya can't see this. Rounds never moves the money.", and Chip in.
4. **Chipping in** (`V2BdayChipInPay`): "Chip in for the stand mixer", "Pay Jordan, then mark it paid.", Your amount, the organiser's pay links (Venmo and Cash App open with the amount filled in; Zelle copies the handle), and Mark as paid, which plays Motion 6, then the bar fills with Motion 33. Each person chooses their own amount; the total counts only what is marked paid (Dec 6).
5. **The organiser chips in too,** with Your amount and Mark as paid and no pay links.
6. **Hidden by the server.** The birthday person can never read the chip-in or who is in. It never shows on the Money tab, in balances or in a group's costs.
7. **The plan's row:** "Stand mixer · $140 of $220 · Jordan's organising", before and after the day.
8. **The chip-in's mark on a wish** (Part C): a wish on the birthday person's list whose link is the chip-in's link reads "The group's chip-in" in place of Claim, as `V2BdayWish` draws, and can't be claimed.

**Tables:** `birthday_chip_ins` (plan, organiser, gift, link, target) and `birthday_chip_in_shares` (chip-in, person, amount, paid at). Server functions `start_chip_in`, `chip_in` (mark your amount paid, or change it), `undo_chip_in`, `change_chip_in` (the organiser), `cancel_chip_in` (the organiser, while nobody else has marked paid).

**Motions:** Motion 10, Motion 6 · Mark as paid, Motion 33 · The chip-in fills.

**Not yet:** moving money; a push or bell row about the chip-in; more than one chip-in per birthday; the organiser marking someone else paid; reminders to chip in; a chip-in outside a birthday plan.

**Done when**

1. Starting a chip-in matches `V2BdayChipInNew`; a second start on the same plan is refused and shows the first.
2. The chip-in and chipping in match `V2BdayChipIn` and `V2BdayChipInPay`, light and dark; the pay links open with the amount; Mark as paid plays Motion 6 then Motion 33; the total counts only what is marked paid.
3. The access tests prove, as each test person, that the birthday person can't read the chip-in or its shares; that only active members of the plan's group, during the plan, can read or chip in; and that only the organiser changes or cancels it.
4. Nothing about the chip-in shows on the Money tab, in balances, or in any cost.
5. The plan's row reads as Builds 7, before and after the day.
6. With `bday-2` in, a wish whose link matches reads "The group's chip-in" and can't be claimed.
7. At the largest text size on a small phone nothing is cut off; the goldens are in; `flutter analyze`, `scripts/check_all.py`, the database tests and GitHub CI pass.

## Decided

1. **Naming:** `bday-3`, plan `docs/sprints/bday-3-plan.md`, branches `bday-3/<topic>`, pull request "Birthday 3 · The gift chip-in".
2. **Reuse money-1's pay sheet pieces:** the amount field (`ExpenseAmountField`) and the pay way tiles (`lib/features/event_pay/pay_way_tiles.dart`) and how they fill a link with an amount. The chip-in sheet is its own file; nothing is written to `expenses` or `expense_shares`.
3. **Limits:** the gift's name uses `event_title_max_length`, the link `pay_link_max_length`, the target and each amount `expense_amount_max_cents`. A target is required and above zero.
4. **An organiser with no pay links:** Chip in shows "Jordan hasn't added a way to be paid yet." and Mark as paid still works (paid in cash, say). The organiser sees a line on the chip-in asking them to add pay links, which opens Pay links.
5. **Going over the target is allowed;** the bar stays full and the line reads "$240 of $220".
6. **The organiser can change the gift, link and target any time in the plan,** and cancel only while nobody else has marked paid. Cancelling removes it, and the row reads "Start a chip-in" again.
7. **The Home card and heads-up words:** "chip in on a gift" stays in the Home card's line from `bday-2` on, since a chip-in can always be started. If Caleb would rather the line follow what's built, `bday-2` says "Sign the card or look at the wishlist." until this piece ships.
8. **The match for Builds 8 is the link,** compared without "https://", "www." or a trailing slash. No link, no match.
9. **After the day,** the chip-in stays readable and markable for the plan's 7 days, so late payers can still mark paid, then closes with the plan.
10. **Testing and goldens** as `bday-1`'s Decided 17 and 18.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Server: the two tables, access rules, functions, tests, the Supabase repository and fake, the seeds, the plan and the index change | `bday-3/server` | this plan approved and `bday-1`'s groundwork pushed; the migration after `bday-1`'s server is merged into `dev` | 3, 4 (server) |
| B | Screens: start, the chip-in, chipping in, the plan row | `bday-3/screens` | A's first commit pushed | 1, 2, 4, 5 |
| C | The chip-in's mark on a wish | `bday-3/wish-mark` | A and B pushed and `bday-2` merged into `dev` | 6 |
| Join | Merges A, B and C, goldens, checks, one pull request "Birthday 3 · The gift chip-in" | `bday-3/chip-in` | A, B and C pushed, `bday-1`'s card merged into `dev` | 7, and 1 to 6 joined |
| Close | Checks, `/rls-audit`, review, phone steps, note and hand-off | `bday-3/close` | the pull request merged | all, on `dev` |

If `bday-2` is still a while off when A and B are done, the join can go without C, and C follows as its own small pull request.

### Part A · Server

- **Owns:** one migration, its tests, `docs/names.json` rows, `lib/features/birthday/chip_in/data/`, the seeds (a chip-in with five in), the spec rows; first commits the plan unchanged and the index change, with `ChipInRepository` and its fake, and pushes that before the migration.

### Part B · Screens

- **Owns:** `lib/features/birthday/chip_in/` (but `data/`) and its line in `plan_rows.dart`.
- **Leaves alone:** `lib/features/event_pay/` and the expense form: it imports what it reuses and says in its part note if anything there had to change.

### Part C · The wish mark

- **Owns:** the state in `bday-2`'s `plan_wishlist` function (a new migration that replaces it) and the tile's "The group's chip-in" in `bday-2`'s friend's wishlist.

### Join and Close

As `bday-1`'s.
