# Rounds+ piece 3 · Part A · The group cost on the server

Built Dec 25, 2026 on `plus-3/group-cost`, from the approved `docs/sprints/plus-plan.md` (approved by Caleb on Dec 25, 2026), piece `plus-3`, Part A. Cut from `dev` at `b3bacaa`, with `plus-1` Part A (pull request 165) already in it. Its own pull request, 174, into `dev`: "Rounds+ 3 · Part A: the group cost on the server".

The close folds this note into `docs/sprints/plus-3.md`.

## What was built

The server side of Builds 1 to 5, and the Done when lines a database can check. No screen, and nothing under `lib/`: nothing in this part changes how a screen looks.

- **Migration** `supabase/migrations/20261226060000_group_cost.sql` (its header lists everything):
  - **Builds 5, the amount.** `pass_charges`: what Apple charged for each period of a pass, to the cent, in the currency Apple charged in. Written only from what Apple signed, by `record_plus_transaction`, which the service role alone can run. It hands the pass to `record_plus_notice` unchanged and keeps the charge.
  - **Builds 1.** A cost can now belong to a group instead of an event: `expenses` gains `group_id` and `pass_charge_id`, and `event_id` may be empty. A group's cost is always one charge of its pass shared out; there is no other way to make one. Its shares are ordinary `expense_shares` rows, so marking paid, Undo, Nudge and balances are the same functions as for an event's cost.
  - **Builds 2 and 5, the split.** `split_pass_cost(charge_id, shares)`: only the buyer, only while they are in the group, only the charge of the period the group has now, and only for amounts that add up to what Apple charged. The buyer picks who is in and each person's amount; the buyer's own share is born paid. `unsplit_pass_cost(charge_id)` takes it back while nobody else has paid.
  - **Builds 3.** With `with_group_costs => true`, the six functions a group's Money tab calls (`money_balances`, `balance_items`, `money_activity`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge`) count the group's own costs beside its events'. `balance_items` and `money_activity` say which is which in a new column, `kind` (`event` or `pass`). The words "Rounds+ for {group}" are the phone's, from the strings file (Part B).
  - **Builds 4, the renewal ask.** Every renewal Apple charges writes a new charge with its ask open. `pass_split_asks()` gives the buyer their open asks; `close_pass_split_ask(charge_id)` is "not now". Nothing is ever split by the server on its own.
  - **Delete group.** `group_has_unpaid_shares` and `delete_group` count a group cost's unpaid shares: "Settle up first" (RD038).
  - **The test switch.** An active test pass (`set_test_plus`) carries a test charge of 3999 cents, so a split can be tried on staging with no purchase. `active` again by the same person is a renewal.
- **Server function** `supabase/functions/apple-notices/`: reads the transaction's own id, the date Apple charged, the price and the currency from what Apple signed, and calls `record_plus_transaction` in place of `record_plus_notice`.
- **Tests:** `supabase/tests/group_cost_test.sql` (197 checks) and two more in the function's own (71, was 69).

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `docs/names.json` | The new table and eight functions |
| `docs/spec/v1-feature-spec.md` | The `pass_charges` row, the changed `expenses` row and the "Updated Dec 25" line (needs Caleb's yes; see "Known bugs and rough edges") |
| `supabase/functions/apple-notices/notice.ts`, `pass_store.ts`, `handler.ts`, `index.ts`, `README.md`, `test_support.ts`, `notice_test.ts`, `pass_store_test.ts` | The four new fields, and the function it calls |
| `mark_made_from_message` (chat-4's function, replaced in this migration) | One test changed so a pass's cost can't be put in an event's chat as a "cost split" line (the audit's finding) |
| `supabase/tests/crew_access_test.sql` | Its list of every security definer function gains this part's six |
| `supabase/tests/multiple_groups_test.sql` | It names the six money functions by their arguments, which gained one |

Checked before the first commit against every open branch and pull request (173 `plus-2/app-icons`, 171 `photos-1/photos`, and the branches `themes-1/engine`, `photos-1/*`, `act-0b/across-test`): none touches these files.

## What was left out, and why

- **Everything on the phone** (Part B, which waits on the boards): the offer to split after buying, the split sheet, the renewal ask, and the Money screens drawing a pass's cost.
- **Telling people.** Nobody is told when a pass is split, and the server sends no push when a renewal can be split. The words for both belong to boards that aren't approved yet ("what a member sees when asked for their share", "the renewal ask"). See A11.
- **Old phones don't see group costs.** See A2.
- **Google Play.** As plus-1: buying is on iPhone first.

## Schema changes

`supabase/migrations/20261226060000_group_cost.sql`:

- New table `pass_charges`. Row-level security on, no policy, nothing granted: nobody reads it through the API. Not sent live.
- `expenses`: `event_id` may be empty; new `group_id` and `pass_charge_id`; a cost has an event or a group, never both; a group's cost always names its charge; one split per charge. The two read policies on `expenses` and `expense_shares` also let a group's members read the group's own costs.
- New functions: `record_plus_transaction` (service role), `pass_cost`, `pass_split_asks`, `split_pass_cost`, `unsplit_pass_cost`, `close_pass_split_ask` (signed in), and two inside helpers nobody can call, `pass_charge_state` and `drop_refunded_split`.
- Dropped and made again with one more argument, `with_group_costs boolean default false`: `money_balances(uuid, uuid, boolean)`, `balance_items(uuid, uuid, uuid, boolean)`, `money_activity(uuid, uuid, boolean)`, `mark_paid(uuid, text, uuid, uuid, boolean)`, `undo_mark_paid(uuid, text, timestamptz, uuid, uuid, boolean)`, `send_balance_nudge(uuid, uuid, uuid, boolean)`. The group-less 1.5 functions of the same names are untouched.
- Replaced: `expense_people`, `group_has_unpaid_shares`, `delete_group`, `set_test_plus`, and chat-4's `mark_made_from_message` (one test, so it refuses a cost with no event).
- New errors: RD106 `pass_cost_not_found`, RD107 `pass_cost_closed`, RD108 `pass_cost_split`, RD109 `pass_cost_not_split`, and 23514 with `shares must list each person once with a whole amount above zero` or `the shares must add up to the charge`. The next free code is RD110.

## Decisions made along the way

All defaults, waiting on Caleb, unless it says otherwise.

- **A1: a pass's cost is kept in the same two tables as an event's cost.** That is what makes "paid back and marked paid like any share" true without a second copy of mark paid, Undo, Nudge and balances.
- **A2: a phone only sees a group's own costs when it asks for them.** The app in the store (1.6) and every build before Part B reads an event's id and title on every Money row and fails on a row without them, so a pass's cost sent to it would break its whole Money tab. Until a phone sends `with_group_costs => true` it sees and marks exactly what it did before. The cost of that: a member on an old phone can be nudged about, or told "marked paid" for, money their Money tab doesn't show, and delete group can say "Settle up first" for it. Updating the app shows it.
- **A3: what Apple charged goes in a table of its own, through a new function.** `record_plus_notice` and its 209 tests are untouched; `record_plus_transaction` calls it and then keeps the charge. Both stay granted to the service role, so the notices function deployed before or after the migration does no harm (before: Apple is answered 503 and sends again).
- **A4: the amount is Apple's price for the product in the buyer's storefront, to the cent, in that currency.** Rounds is sold in the United States and Canada, so a charge is in USD or CAD; Money shows no currency anywhere, and this part doesn't convert. Sales tax Apple adds on top isn't in Apple's price, so it isn't in the split. A transaction with no price, or a price of nothing, leaves nothing to split.
- **A5: only the charge for the period the group has now can be split,** not an older one, not a refunded one, and not after the pass has ended. The buyer must still be in the group.
- **A6: the phone sends each person's amount.** Even shares are the phone's default (Decided 8); the server checks only that every person is an active member listed once with a whole amount above zero, that someone besides the buyer is in, and that the amounts add up to the charge or fall short of it by less than a cent each (so 39.99 among four can be 10.00, 10.00, 10.00, 9.99, or four times 9.99 with the buyer keeping the odd cents). Never more than Apple charged.
- **A7: the buyer can take a split back while nobody else has paid,** and split again another way. After someone has paid it stays. An event cost's "change" and "delete" don't work on a pass's cost.
- **A8: a refund from Apple removes the shares nobody has paid.** What people already paid back stays on the books as paid; the buyer settles that outside Rounds, like all money in Rounds (Decided 8). If Apple undoes the refund the removed shares don't come back.
- **A9: "asked once" is kept on the server,** so the ask doesn't come back on a second phone or after a reinstall. Splitting answers it too. A buyer who said "not now" can still split from the pass's row while that period runs.
- **A10: Decided 9 holds by itself.** A split is a list of people fixed at the moment of the split; someone who joins later is in none of them.
- **A11: nobody is told about a split, and the server sends no renewal push.** Both need words and a place to land that only the boards can give. Once the boards for "asked for their share" and the renewal ask are approved, the push is one small migration and two strings. Until then a member finds their share in Money, and the buyer is asked when they next open the app (Part B reads `pass_split_asks`).
- **A12: a member who leaves still owes their share,** as with an event's cost, and a buyer who leaves is still owed. The shares stay on the books either way.
- **A13: deleting a group takes its charges and its settled costs with it.** `delete_account` is untouched: when it deletes a group its only member owned, nobody else is in that group to owe anything.
- **A14: the test charge is 3999 cents, yearly,** whatever the test pass's state was set to before.
- **A15: a sandbox purchase can be split like a real one.** App Review and TestFlight buy in Apple's sandbox against the live server (plus-1 A3), and App Review has to be able to see the split. So a TestFlight tester's free purchase writes a 39.99 charge its buyer can share out on live. It unlocks nothing and moves no money: anyone can already add an event cost of any amount and ask friends to pay it back.
- **A16: undo never puts a share back as owed on a refunded charge.** Once Apple has refunded a period, an Undo of "marked paid" on its shares answers "nothing to undo".
- **A17: a charge over the most a cost can be (`expense_amount_max_cents`, 10,000.00) isn't kept.** It can't happen at 39.99 in USD or CAD; it guards a storefront with a large-number currency if Rounds is ever sold in one.

One thing the plan doesn't say, for the coordinator: **which part makes the Money screens draw a pass's cost.** Part A reads as server only ("counting it"), and Part B as the offer, the split sheet and the renewal ask. Drawing the row "Rounds+ for {group}" in Money, the balance and Settle up changes those screens, so it needs the boards. This part leaves it to Part B.

## Names added or changed

In `docs/names.json`: table `pass_charges`; functions `record_plus_transaction`, `pass_charge_state`, `drop_refunded_split`, `pass_cost`, `pass_split_asks`, `split_pass_cost`, `unsplit_pass_cost`, `close_pass_split_ask`. No name changed, none retired.

## For the other parts

**Part B, the contract.**

| Call | Who | Answers |
| --- | --- | --- |
| `pass_cost(target_group_id)` | A member | Null unless the caller bought the group's pass. Else the newest charge: `{charge_id, plan, amount_cents, currency, charged_at, period_ends_at, renewal, state, ask_open, test}`, and when `state` is `split` also `{expense_id, people_count, unpaid_cents, can_unsplit}`. `state` is `open` (can be split), `split` or `closed` |
| `pass_split_asks()` | Anyone signed in | Rows `(charge_id, group_id, group_name, plan, amount_cents, currency, charged_at, renewal)`: the caller's charges still to ask about. `renewal` false is the first purchase (the thank-you moment), true is a renewal |
| `split_pass_cost(charge_id, shares)` | The buyer | `shares` is `[{"user_id": "...", "amount_cents": 1000}, ...]`, the buyer included if they take a share. Answers the `expenses` row. RD106, RD108, RD107, 23514, RD035 `nobody_to_split_with`, RD023 `member_not_found` |
| `unsplit_pass_cost(charge_id)` | The buyer | RD109 if not split, RD034 `share_paid` once someone else has paid |
| `close_pass_split_ask(charge_id)` | The buyer | "Not now". Safe to call twice |

- **To show group costs**, `SupabaseMoneyRepository` passes `with_group_costs: true` on the six grouped calls. Then: `balance_items` and `money_activity` rows have `kind`, and for `kind = 'pass'` their `event_id` and `event_title` are null (`money_rows.dart` reads both as non-null today); `mark_paid`'s answer gains `pass_count`, and `event_titles` can be empty; a row read straight from `expenses` can have a null `event_id` and no `events(title)`.
- **`balance_paid`'s data** for a single pass cost is `{expense_id, group_cost: "pass"}` with no `note` or `title`. The inbox row and `send-push` need words for it; today they would fall back to the many-costs wording.
- **A group cost's `note`** is the stand-in `Rounds+`. Don't show it; word the row from the strings file with the group's name.
- **On staging:** `set_test_plus(group, 'active')` gives a 39.99 test charge to split; calling it again makes a renewal to ask about.
- **The close:** `docs/RELEASES.md` needs no new step. The first sandbox purchase should be checked for the price arriving: `pass_cost` should say 3999 (or 499) and the right currency.

## Known bugs and rough edges

- **The spec row waits on Caleb.** `scripts/check_all.py` fails with `table "pass_charges" is not in the data model` until `docs/spec/v1-feature-spec.md` has the row, and that file is Caleb's to change. Asked on a card in the thread.
- **Old phones and pass costs:** see A2.
- **Apple's price field** (`price`, the price times 1000, and `currency`) is read as Apple's own App Store Server Library describes it. No real purchase has been through it yet; nothing can be test-bought until the Paid Apps agreement is done.
- **Upgrading from monthly to yearly.** Apple ends the monthly period early and charges for the year. A split of the monthly charge stays as it was beside any split of the yearly one, unless Apple sends the monthly one as refunded. The buyer can take the old split back while nobody has paid it.
- **Currency.** Money shows amounts with no currency. A buyer on Canada's App Store shares out 54.99 Canadian (or whatever Apple's price is there) and everyone sees "54.99". Fine while a group shares one country; Part B's boards should say if the pass's row needs the currency.
- **The test switch, staging only.** Turning a test pass off, or another member setting it afresh, takes the test charges and their splits with it, paid shares too.
- **Not run:** two sessions at the very same moment (the locks were read, not raced), and PostgREST choosing between the functions over HTTP (checked from their signatures).
- **`supabase db lint` wasn't run:** no Docker in the build container. CI runs it.

## Done-when checks

| Done when | Result | How |
| --- | --- | --- |
| A buyer splits a yearly pass among four people and each sees their share in Money | Passed on the server; the screens are Part B | `group_cost_test.sql`: Sam splits 3999 four ways; Jordan, Alex and Riley each read their share through `money_balances`, `balance_items` and `money_activity` |
| Marking a share paid settles it exactly as an event cost does | Passed | The same `mark_paid` and `undo_mark_paid`; one mark settles an event share and a pass share together; the owed person can mark it too; Undo puts both back |
| A member who never pays loses nothing | Passed | `group_has_plus` stays true with three shares unpaid; no paid rule reads shares |
| Delete group's "Settle up first" counts these shares | Passed | `delete_group` answers RD038 until the last share of the pass is paid, then deletes |
| A renewal asks the buyer once | Passed on the server; the ask's screen is Part B | A renewal writes a new charge with its ask open; "not now" closes it for good; nothing is split meanwhile |
| The screens match their boards, light and dark | Not this part | Part B |

## Phone steps

None for this part: it changes no screen. After it merges, one thing is worth a look on a phone signed in to staging: the Money tab, a balance, Settle up and Nudge in a group behave exactly as before.

## Checks

- Database tests on a scratch Postgres 16 built from every migration: 113 of 113 files pass (5,920 checks), `group_cost_test.sql` among them, and `supabase/seeds/cases_test.sql`.
- `deno test` and `deno lint` in `supabase/functions/apple-notices`: 71 passed, lint clean.
- `python3 scripts/check_all.py`: names, Dart, release guards, push words, board shots and tour clean; the reference check fails on the one spec row above.
- The access rules were audited by the `rls-auditor`, on a copy of the built database. It found no way to read or change another group's or another person's data, and no way for a signed-in person to make a charge. Four findings were fixed in the migration with tests: a pass's cost could be put in an event's chat as a "cost split" line; Undo after a refund could put a share back as owed; a charge too big to be a cost was offered to split; a person leaving at the very moment of a split could be given a share. The rest are decisions A2 and A15 and the rough edges above.
- gitleaks over the changed files: no leaks.
- No Dart changed, so `flutter analyze` and the Flutter tests are left to CI.
