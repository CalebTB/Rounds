# Rounds+ piece 1 · The new prices

Built Dec 27, 2026 on `plus-1/prices`, cut from `dev` at `3ede6c6` (after pull requests 165, 174 and 175, all merged). One pull request into `dev`: "Rounds+ 1 · The new prices". A small change on top of Part A (`docs/sprints/plus-1-part-a.md`) and plus-3 Part A (`docs/sprints/plus-3-part-a.md`), for Caleb's call of Dec 27, 2026.

The close folds this note into `docs/sprints/plus-1.md`.

## Why

Rounds+ was $39.99 a year or $4.99 a month for a group (Caleb, Dec 16, 2026). On Dec 27, 2026 he changed it: "lets change the yearly to 25 a year for a group, and monthly to 2.99", and then, asked whether the yearly is $24.99 or an even $25, "24.99 is fine".

So Rounds+ is **$24.99 a year or $2.99 a month**, for the whole group. Twelve months of monthly come to $35.88, so the yearly pass saves $10.89, which is 30%.

## Where the price lives

The price is set in one place, on the products in App Store Connect. The app shows the price Apple gives it for each product, and the server keeps what Apple charged, read from each signed transaction (`record_plus_transaction`). Neither has a price written in it, so no screen, string or rule changes here.

## What was built

- **Migration** `supabase/migrations/20261227200000_plus_test_charge.sql`: the test switch's charge goes from 3999 cents to 2499. An active test pass (`set_test_plus`, staging and local only, never live) carries a test charge so a split can be tried with no purchase, and it should show the amounts a real yearly pass will. Only that number and the function's comment change; its grants stay. Test charges already made keep their amount.
- **Tests:** `supabase/tests/group_cost_test.sql` (still 197 checks) uses the new prices throughout: Apple's charges are 24.99 and 2.99 where they were 39.99 and 4.99, the test charge is 2499, and every share and balance that follows from them is worked out again. Each check proves what it proved before: four people sharing a yearly pass with a cent left over (625, 625, 625, 624), a cent too many and two cents too few refused, 2.985 rounding up to 2.99, the buyer out of a monthly split, uneven shares that add up. The function's own tests (`notice_test.ts`, `pass_store_test.ts`, `test_support.ts`) use 24990 as Apple's price where they used 39990, and 34990 as the Canadian example where they used 54990.
- **The App Store Connect steps** in `supabase/functions/apple-notices/README.md`: the table of products is headed "Yearly, $24.99" and "Monthly, $2.99".
- **The plan** `docs/sprints/2.0-plan.md`: its Price line and the first of Caleb's calls say the new prices, with the date and what they were.
- **plus-3 Part A's note:** the test charge (A14 and two other lines), and the amounts in A15, A17, the staging line, the close's check and the Canadian example.

## What was left out, and why

- **The boards.** The Buy screen, the split and the Money boards on the "Rounds · Rounds+" canvas still show $39.99, $4.99 and $5.71 each. They belong to the thread drawing the Rounds+ boards, which has been told. "Save 30%" on the yearly plan stays true: it is 30% at the new prices.
- **The two migrations that say 3999** (`20261226060000_group_cost.sql`, in the function and its header). A committed migration isn't edited; the new one says what changed.
- **Pull request 176** ("Rounds+ 1 · Nine groups per person", open when this was built) rewrites the same App Store Connect steps for nine groups. This branch is cut from `dev`, not from that one, and changes only the table's heading line there, which 176 leaves alone. The two merge cleanly in either order (tried).
- **`docs/plan/sprint-plan.md`**, the old Rounds+ sprint entry, still says "a monthly price" is not yet and gives a placeholder of $19.99 a year. It was out of date before this change and is read-only. No line of `docs/spec/v1-feature-spec.md` names a price.

## Decisions made along the way

- **P1** (Caleb, Dec 27): **$24.99, not an even $25.00.**
- **P2** (default): **the test charge follows the yearly price.** It could have stayed 3999, since it is only an example, but then a split tried on staging would show amounts no real group will see.
- **P3** (default): **the tests use the real prices.** The server takes whatever Apple charged, so the old amounts would still have passed. They were changed so the tests read like the product, and so a search for the old prices finds nothing left to change.
- **P4** (default): **the Canadian example in the tests and notes is 34.99.** It is an example only. Apple sets each country's price from the US one when the products are made, and Caleb can change any of them there.

## Done when

No line of the plan's "Done when" lists changes.

## How it was checked

- Every database test file on a scratch Postgres 16 with every migration applied in order: 113 of 113 files pass, `group_cost_test.sql` with its 197 checks.
- The function's tests: `deno test`, 71 pass.
- `python3 scripts/check_all.py`.
- The access audit wasn't run: `create or replace` keeps the function's grants, and nothing about who can call or read what changes.
- Nothing on a phone, since there is no screen.

## For Caleb, in App Store Connect

When the products are made (`supabase/functions/apple-notices/README.md`, once the Paid Apps agreement is done): every yearly product at **$24.99** and every monthly product at **$2.99**, US price, with Apple working out the other countries. Nothing has been bought yet, so there is no old price to change for anyone.

## Phone steps

None for this change. For the plus-1 and plus-3 closes: the Buy screen shows $24.99 a year and $2.99 a month, and after a sandbox purchase `pass_cost` says 2499 (or 299).
