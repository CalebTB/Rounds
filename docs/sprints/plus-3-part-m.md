# Rounds+ piece 3 · Part M · Money shows the pass's cost

Built Dec 28, 2026 on `plus-3/money`, from the approved plan `plus-plan.md` (approved by Caleb on Dec 27, 2026, 4:54 PM Central), piece `plus-3`, Part M, with one addition he approved in the thread (Dec 28, 11:05 AM Central): a small server read. Cut from `dev` at `917d36b`, with `dev` at `ba34572` (the four themes, search's close, Apple's store) merged in. Its own pull request into `dev`: "Plus 3 · Part M: Money shows the pass's cost".

The close folds this note into `docs/sprints/plus-3.md`.

## What was built

Once whoever bought Rounds+ has split its cost, everyone in the split sees it in Money as they see any other cost.

- **Money and Activity.** The cost reads "Rounds+" over "The Usuals · $24.99", with the Rounds mark in place of the money icon. A balance it makes says "Rounds+" where an event's name would be, on Money, on Home and on a member's page.
- **The cost opened.** "Rounds+ for The Usuals", "Yearly · You paid Apple on Jan 9" (or "Sam paid Apple"), the amount, "Split evenly between 7 · $3.57 each", and who is in. The buyer also reads "Everyone has Rounds+, paid or not." There is no pencil; the buyer has `PassCostMenu`'s place in the top bar, which Part B fills.
- **Settle up and Owed to you.** "Rounds+ for The Usuals" over "Yearly · $24.99 split 7 ways", and on Settle up "You have Rounds+ either way. Rounds never touches the money." Mark as paid and Undo work as for any cost.
- **The bell.** "Sam split Rounds+ among 7 of you. Your share is $3.57." with Pay, until the share is paid. Pay, the row and its push open Settle up with Sam, inside Home.
- **A one-off's Money** asks the server exactly what it asked before.

## Schema changes

`supabase/migrations/20261228173000_pass_split_charges.sql` adds one read-only function and changes nothing else.

- **`pass_split_charges(target_group_id)`** returns `expense_id`, `plan` and `charged_at` for each pass charge the group's buyer has split, the newest first. Any active member may call it.
- Errors: RD001 signed out, RD006 not a member. No new code, so RD125 is still free.
- A charge nobody has split isn't in it, and it never returns Apple's id, the currency, the period's end or a refund.

It was needed because the plan and the day Apple charged are in `pass_charges`, which nobody reads, and `pass_cost` answers only the buyer. Without it a member would read neither "Yearly" nor the day.

## For the other parts

- **Part B:** `PassCostMenu(expenseId:)` is in the opened cost's top bar, shown only to the buyer, as the last thing on the right. After a change or an undo of the split, invalidate `moneyOverviewProvider`, `expenseProvider(id)` and `balanceItemsProvider`. Undone, the opened cost says it couldn't be found, so leave the page first. The words for a pass's cost are in `lib/features/money/pass_cost_words.dart`, the only file in `lib/` that may show them.
- **Any test:** `FakeMoneyRepository.splitPass` makes a pass's cost, and `test/features/money/pass_cost_kit.dart` has the boards' world.
- **`Expense.eventId` and `eventTitle` throw for a pass's cost.** Ask `kind` first wherever one can come. The event page's costs never hold one.

Files this part touched outside the ones it owns:

| File | Why |
| --- | --- |
| `lib/features/home/saved/money_overview_json.dart` | Home's saved plans keep a pass's cost. Agreed with the coordinator |
| `docs/names.json`, `supabase/tests/crew_access_test.sql` | The new function's name, and its place on the list of functions that run as their owner |
| `test/support/fake_money_repository.dart`, `test/features/home/saved/saved_plans_json_test.dart` | The stand-in for tests, and the saved plans |

## Decisions made along the way

All defaults, waiting on Caleb, but M1.

- **M1: the server read.** Caleb's yes, Dec 28.
- **M2: the buyer's chip in Activity reads "4 owe $14.28",** as every cost does today, where the board draws "You're owed $14.28". Motion 71's note says only the icon is new.
- **M3: Who's in keeps today's order and words:** the payer, you, those who have paid, then those who owe, and "Owes $3.57" on your own row, where the boards list people in the crew's order and write "Owe $3.57".
- **M4: the two lines that say people have Rounds+ show only while the group does.** Once it ends, the opened cost has no line and Settle up has today's.
- **M5: "You have Rounds+ either way" takes the place of the usual line** whenever a pass's share is among what is owed, even beside an event's.
- **M6: in the bell, a split with only you in it reads "Sam split Rounds+ with you."** The boards have no words for it. The push still says "among 1 of you" (Part N's open point).
- **M7: shares that differ read "Split between 7"** with no amount each.
- **M8: the day has its year once it is in an earlier one:** "Jan 9, 2027".
- **M9: marked paid with other costs,** the Paid line reads "Game night and Rounds+", or "3 costs" from three on. Venmo's note says "Rounds+".
- **M10: the cost stays in Money, by name, after Rounds+ has ended.** People still owe for it.

## Not built, on purpose

- Splitting, changing or undoing a split on the phone: Part B.
- The boards' "Casey added Ice to the bring list" in the bell: the app has no such row.

## Known bugs and rough edges

- **The push for a split with one other person** still says "among 1 of you".
- **Never run on a phone or against a real server.** The app's tests use stand-ins; the database tests ran on a scratch Postgres.
- **The edit form can't open a pass's cost.** Its address, written by hand, breaks. No button, push or link in the app leads there: a pass's cost has no pencil.

## Done-when checks

| Done when | Result | How |
| --- | --- | --- |
| The buyer and a member each see the boards' Money, opened cost and Settle up | Passed in tests | `pass_cost_screens_test.dart`, and 12 new goldens, looked at beside the boards |
| Marking paid and Undo work as for an event's cost | Passed in tests | `pass_cost_screens_test.dart`, `supabase_pass_costs_test.dart` |
| Every existing golden is unchanged | Passed: none remade, the four themes' included | `board_shots_test.dart` |
| A one-off's Money is unchanged | Passed | `supabase_pass_costs_test.dart`: its calls never ask for a group's costs |

## Phone steps

Until Part B is in, a split can only be made with a database call. Staging is fine once this part's migration and Photos 2's have run there; pull request 203 (Photos 2), whose first migration would have stopped on a `pass_split` notification, merged on Dec 28. A local stack is fine too.

As someone in the group, with the group's id and the buyer's, in the SQL editor:

```sql
begin;
select set_config('request.jwt.claims',
  '{"sub": "<buyer id>", "role": "authenticated"}', true);
select public.set_test_plus('<group id>', 'active');
with people as (
  select m.user_id, count(*) over () as n,
         row_number() over (order by m.user_id = '<buyer id>' desc, m.joined_at) as place
    from public.memberships m
   where m.group_id = '<group id>' and m.left_at is null
), charge as (
  select c.id, c.amount_cents from public.pass_charges c
   where c.group_id = '<group id>' order by c.charged_at desc limit 1
)
select public.split_pass_cost(charge.id, (
  select jsonb_agg(jsonb_build_object('user_id', p.user_id, 'amount_cents',
    charge.amount_cents / p.n
    + case when p.place = 1 then charge.amount_cents % p.n else 0 end))
    from people p))
  from charge;
commit;
```

`set_test_plus` with `'off'` takes the test pass and its split away again; the bell rows stay.

1. **As the buyer, Money.** Everyone else is under Owed to you with "Rounds+" under their name, and Activity starts with Rounds+ and the Rounds mark.
2. **Tap it.** "Rounds+ for" your group, "Yearly · You paid Apple on" today, the even split, Nudge beside each person, and "Everyone has Rounds+, paid or not."
3. **As a member, the bell.** "… split Rounds+ among … of you", with Pay. Tap Pay: Settle up shows the one line and "You have Rounds+ either way."
4. **Mark as paid, then Undo, then Mark as paid again.** The balance goes, comes back and goes. The buyer's phone follows by itself.
5. **As the member, Activity, and tap Rounds+.** The same page with the buyer's name, no Nudge and no line under the list.
6. **Dark mode, and the largest text,** on Money, the opened cost and Settle up.
7. **A one-off's Money** looks as it did.

## Checks

- Database tests on a scratch Postgres 16 built from every migration: 120 of 120 files pass, `pass_split_charges_test.sql` (17 checks) among them.
- The app's tests for money, Settle up, the bell, pushes, Home, a member's page and the pay sheets pass, and so do all the goldens. The rest are left to CI.
- `python3 scripts/check_all.py`: clean. `flutter analyze`: no issues.
- The new function was audited by the `rls-auditor` on a copy of the built database, as the buyer, a member in the split, one left out, one of another group, one who left, one removed, someone in no group and signed out. Nobody reads anything they shouldn't, and nothing needed fixing. It noted that `charged_at` holds the time as well as the day, so a member could read when in the day the buyer paid. The app shows the day alone.

## For the close

- **The spec's row for `pass_charges`** says nobody reads it but the buyer. It needs a sentence for `pass_split_charges`, on Caleb's yes.
