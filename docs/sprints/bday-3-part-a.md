# Birthday piece 3 · Part A · The server

Built Dec 18, 2026 on `bday-3/server`, from the approved `docs/sprints/bday-3-plan.md` (approved by Caleb on Dec 17, 2026), Part A. Cut from `dev` at `f773c9a`, once `bday-1`'s server (PR 124) had merged. Part A has no pull request of its own: it reaches `dev` through the join's, "Birthday 3 · The gift chip-in". Part B (screens) was cut from this branch's first push, `545f17d`.

The close folds this note into `docs/sprints/bday-3.md`.

## What was built

The server half of Builds 1 to 6, and Done when 3 and the server side of 1 and 4.

- **The first push (`545f17d`)**: the approved plan, unchanged; the "Design:" index change; and `lib/features/birthday/chip_in/data/`: the models (`ChipIn`, `ChipInShare`, with `paidCents`, `toGoCents` and `othersPaid`), `ChipInFailure` and its codes, the `ChipInRepository` interface, `SupabaseChipInRepository` and `chipInRepositoryProvider`. The fake is `test/support/fake_chip_in_repository.dart`: `FakeChipInRepository.priya()` is the boards' case (Jordan organising a stand mixer, $140 of $220, five in, Jordan's pay links), and the fake keeps the server's rules.
- **Migration** `supabase/migrations/20261218200000_birthday_chip_in.sql` (its header lists everything):
  - Tables `birthday_chip_ins` (one per plan) and `birthday_chip_in_shares` (one per chip-in and person), row-level security on both. Each is read through the plans' own policy, so bday-1's one rule, `sees_birthday_plan`, decides: an active member of the plan's group, not its birthday person, from the plan's opening through its 7 days after. Nobody writes either from the phone.
  - `plan_chip_in(target_plan_id)`: the plan's chip-in, or no row. With the organiser's name and pay links, `you_organise`, `your_cents`, and `shares` (`person_id`, `name`, `amount_cents`, `paid_at`), first marked first.
  - `start_chip_in`, `change_chip_in`, `cancel_chip_in` (the organiser's), `chip_in` and `undo_chip_in` (everyone's, the organiser's too).
  - Helpers `chip_in_details` (trims and checks the gift, link and target) and `chip_in_seen` (the chip-in a write is about, locked, once the caller sees its plan), and the trigger `profiles_birthday_chip_ins` (`chip_ins_follow_profile`).
- **Seeds**: in `supabase/seeds/cases.sql`, Sam organises a stand mixer in Priya's plan, $220, with Sam, Marcus, Dana, Leo and Nina in for $140; Jordan and Alex haven't chipped in. Sam now has pay links. `cases_test.sql` checks it (32 checks).
- **Names and spec**: the two tables and nine functions in `docs/names.json`; the spec's rows for the two tables, Caleb's edit with the plan.

## What was left out, and why

- **`test/support/app_harness.dart` is not changed.** It isn't a file Part A owns. Part B adds the `chipInRepositoryProvider` override to it if its screen tests go through the harness.
- **No screen changes.** Every screen and the plan's row are Part B; the wish mark is Part C.

## Schema changes

Two new tables, `birthday_chip_ins` and `birthday_chip_in_shares`. No new `app_config` key: the limits are `event_title_max_length`, `pay_link_max_length` and `expense_amount_max_cents` (Decided 3). New errors: RD090 `chip_in_not_found`, RD091 `chip_in_started`, RD092 `chip_in_not_organiser`, RD093 `chip_in_paid_in`. The next free code is RD094. (bday-2 took RD088 and RD089, agreed with its server thread.)

## Decisions made along the way

Defaults Caleb can change:

- **A1** (default): **a friend reads the chip-in through `plan_chip_in`**, a security definer function, as bday-1 reads plans (its A1). It has to name someone who has since left the group, whom the profiles rule would hide. The tables can also be read directly through row-level security.
- **A2** (default): **a chip-in can be started any time a friend sees the plan, its 7 days after included.** Decided 9 keeps it markable after the day; nothing said starting stops at the day.
- **A3** (default): **a share is only ever marked paid.** There is no "I'll chip in" without paying, so `paid_at` is never empty and the total is the sum of the shares. Changing an amount keeps the first `paid_at`, so the order in Who's in doesn't move.
- **A4** (default): **the link is only trimmed and checked for length.** No check that it looks like a web address.
- **A5** (default): **someone who leaves the group keeps their share**, and it still counts and still shows with their name, as their note on the card does. They can't read or change it once they've left.
- **A6** (default): **a deleted account takes its shares, and every chip-in it organises with all their shares.** A plan dropped by bday-1 (the birthday person left before the day, or their birthday moved past) takes its chip-in with it.
- **A7** (default): **the organiser's pay links are their current ones**, read each time. An organiser who has left the group still shows theirs.
- **A8** (default): **the seeded organiser is Sam, with pay links**, not Jordan as on the boards. No seeded person had pay links, and Chip in needs them to show its tiles; Sam is the full case. Sam's links now also show wherever Money shows a person's pay links, such as paying Sam back. Jordan and Alex are left out so either can chip in.
- **A9** (default): **no rate limit.** A chip-in per plan and a share per person per chip-in is the most anyone can write.
- **A10:** the fake's limits (60, 100, $10,000) are written in, as `fakeEventLimits.title` and `fakeMoneyLimits` have them.

One thing to look at, not changed: Decided 3 caps the gift's link at `pay_link_max_length`, which is 100 characters. Many shop links are longer (a Secret Santa wish link may be 2,000, `wish_link_url_max_length`). Built as the plan says; switching to `wish_link_url_max_length` would be a one-line change in `chip_in_details` and the fake.

## Names added or changed

Tables `birthday_chip_ins`, `birthday_chip_in_shares`. Server functions `plan_chip_in`, `start_chip_in`, `chip_in`, `undo_chip_in`, `change_chip_in`, `cancel_chip_in`, `chip_in_details`, `chip_in_seen`, `chip_ins_follow_profile`. All in `docs/names.json`.

## For the other parts

- **Screens (B):** read `chipInRepositoryProvider` (`lib/features/birthday/chip_in/data/chip_in_repository_provider.dart`). `forPlan` is null until someone starts one. `start` throws `started` on a second start: read `forPlan` again to show the first (Done when 1). `cancel` throws `othersPaid` once anyone but the organiser is in. The organiser chips in with `chipIn` like anyone. Amounts are whole cents. `payLinks.isEmpty` is Decided 4's "hasn't added a way to be paid yet".
- **The wish mark (C):** the chip-in's `link` is stored trimmed, as typed. Decided 8's match (no "https://", "www." or trailing slash) is C's to do in `plan_wishlist`.
- **The join:** `design/INDEX.md`, `design/index.json`, `docs/names.json`, the spec and `crew_access_test.sql`'s definer list are also changed by `bday-2/server`, in the same places. Keep both; bday-2's index section goes before bday-3's.

## Known bugs and rough edges

None known.

## Done-when checks

- **3:** `supabase/tests/birthday_chip_in_test.sql`, 97 checks: signed out, no caller, each of the seven people, the birthday person (before and after the day), another group, no group, a plan not open yet and a closed one, every function and every direct write, the limits, a second start, the organiser's change and cancel, going over the target, undo, leaving, deleted accounts and a dropped plan.
- **4 (server):** the same test checks no expense, expense share or bell row is written, and the organiser's balances stay empty.
- **1 (server):** a second start is refused with RD091, even with bad details.

## Phone steps

None for this part on its own: no screen reads the server until the join. From the seed, the join's phone steps can sign in as Jordan or Alex to chip in to Sam's stand mixer in Priya's plan, and as Sam to see it as the organiser.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- All 101 database test files pass on a scratch Postgres with pgTAP (`/mnt/project-files/tools/scratch-db/`), and `supabase/seeds/cases_test.sql` passes (32 checks). The definer function list in `crew_access_test.sql` names the new functions.
- `flutter test test/features/birthday test/docs`: passed. `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean.
- The full Flutter suite runs on the join's pull request.
