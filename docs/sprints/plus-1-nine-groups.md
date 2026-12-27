# Rounds+ piece 1 · Nine groups per person

Built Dec 27, 2026 on `plus-1/nine-groups`, cut from `dev` at `722feb5` (after pull requests 165 and 174, both merged). Pull request 176 into `dev`: "Rounds+ 1 · Nine groups per person". A small change on top of Part A (`docs/sprints/plus-1-part-a.md`), for Caleb's call of Dec 27, 2026.

The close folds this note into `docs/sprints/plus-1.md`.

## Why

Part A's decision A1 let one person hold a pass for up to 3 groups at once, the coordinator's default. Caleb replaced it on Dec 27, 2026, in two comments on the three-group screen of the Rounds+ canvas: "no limit on hwo many times you can purchase it for a group", and then, told that Apple needs a pair of products for every pass one person holds at once, "9 should be fine, since i dont think that will ever be a concern".

So nobody is told there is a limit, and nine is the real ceiling.

## What was built

- **Migration** `supabase/migrations/20261227190000_plus_nine_groups.sql`: `app_config`'s `plus_slots` goes from 3 to 9. Nothing else changes. Part A's migration already built the tables and functions for 1 to 9: `group_passes.slot`'s check, `plus_product_id`, `start_plus_purchase` and `record_plus_notice`.
- **Tests:** `supabase/tests/rounds_plus_nine_groups_test.sql` (49 checks): one person buys for nine groups and is given slots 1 to 9 with each slot's two products; a tenth at once answers RD095 `plus_no_slot`; another member can still buy for that tenth group; a refunded pass frees its slot for another group; a product for a slot past nine is `unknown_product`. `supabase/tests/rounds_plus_pass_test.sql` expects 9 where it expected 3 (two lines; still 209 checks).
- **The App Store Connect steps** in `supabase/functions/apple-notices/README.md`: nine subscription groups and 18 products, where it listed three and six.
- **Part A's note:** A1, A12 and its phone steps say what changed.

## What was left out, and why

- **No screen.** Someone paying for nine groups at once who tries a tenth gets RD095 from `start_plus_purchase`. There is no board for that, and Caleb's call is that nobody is told of a limit, so Part B shows its ordinary "didn't go through" line. That is Part B's.
- **The spec's `app_config` row** (`docs/spec/v1-feature-spec.md`) wasn't in pull request 176: the spec is Caleb's to change, or to say yes to. He said yes on Dec 27, 2026, and the row says 9 since the docs pull request that followed (`docs/spec-nine-groups`).
- **Part A's migration header** still says 3. A committed migration isn't edited; the new one says what changed.

## Decisions made along the way

- **N1** (default): **the server goes to 9 now, before the products exist.** A person is always given the lowest slot Apple isn't still charging them for, so slots 4 to 9 are only reached by someone already paying for three or more groups. If such a slot's products aren't in App Store Connect yet, Apple has nothing to sell and the purchase fails on the phone, before the server hears of it. All 18 should exist before a build with Rounds+ goes to TestFlight or App Review.
- **N2** (default): **a tenth is refused the way a fourth was,** with RD095 and no new code or wording.

## Done when

No line of the plan's "Done when" list changes. Decided 1 ("a person in three groups who wants it for all buys three") holds for up to nine groups.

## How it was checked

- Every database test file on a scratch Postgres 16 with every migration applied in order: 114 of 114 files pass.
- `python3 scripts/check_all.py`.
- Not run: the function's Deno tests, since no function code changed, and nothing on a phone, since there is no screen.

## Phone steps

None for this change. For the plus-1 close: with the 18 products made, buy for a fourth group in the sandbox as someone already paying for three, and see the fourth pass turn on.
