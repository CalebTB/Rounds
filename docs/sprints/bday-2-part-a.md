# Birthday piece 2 · Part A · The server

Built Dec 18, 2026 on `bday-2/server`, from the approved `docs/sprints/bday-2-plan.md` (approved by Caleb on Dec 17, 2026), Part A. Cut from `dev` at `f773c9a`, after bday-1's server (PR 124) merged. No pull request of its own: the join (`bday-2/wishlist`) merges this branch with Part B's and opens the one pull request, "Birthday 2 · The wishlist".

The close folds this note into `docs/sprints/bday-2.md`.

## What was built

The server half of Builds 1 to 5 and 8, and Done when lines 2 and 4, with the server side of 1's limit and 5.

- **The first commits** (pushed first, at `5310353`, for Part B to cut from): the plan, unchanged; the "Design:" change moving `V2BdayWish` and `V2BdayWishMine` under "Birthday piece 2 · The wishlist" in `design/INDEX.md` and `index.json`, with Motion 20 listed there too; the spec's rows for the two tables ("Caleb's edit"); the names; and `WishlistRepository` with its Supabase side, its provider and `FakeWishlistRepository`.
- **Migration** `supabase/migrations/20261218190000_birthday_wishlist.sql` (its header lists everything):
  - `wishlist_items`: one list per person for every group, up to `wish_links_max_count` (10) links, each an http or https link and an optional name, with Secret Santa's link and name rules and lengths (Decided 3). The owner reads, adds, changes and removes their own straight on the table; the server sets the owner, the order (newest at the end) and the times, and refuses an eleventh.
  - `wishlist_claims`: one claim per wish per plan. Written only by the functions; a friend can read only their own claims on a plan they see.
  - `plan_wishlist(target_plan_id)`: a plan's wishes in the owner's order, each `open`, `taken` or `yours` for the caller, never who. Only for a friend who sees the plan (bday-1's `sees_birthday_plan`: active member of its group, not the birthday person, from 14 days before until 7 days after).
  - `claim_wish(target_plan_id, target_item_id)` and `unclaim_wish(...)`: claim (again is a no-op), and undo only your own.
  - Triggers: the order and count (`wishlist_place_item`), a leaver's claims in that group's plans go (`wishlist_drop_claims_on_leave`), a deleted account takes its list and its claims (`wishlist_follow_profile`). Removing a wish removes its claims (a foreign key), telling nobody.
- **The app**: `lib/features/birthday/wishlist/data/`: `wishlist_repository.dart` (the interface), `wishlist_models.dart` (`Wish`, `WishState`, `PlanWish`), `wishlist_failure.dart` (`WishlistProblem` and `wishlistProblemForCode`), `supabase_wishlist_repository.dart` and `wishlist_repository_provider.dart` (`wishlistRepositoryProvider`).
- **Seeds**: in `supabase/seeds/cases.sql`, Priya has five wishes (the board's), and on her open plan in The Usuals Sam has claimed the Film camera and Marcus the Cookbook. Sam has three of his own (Wool socks, Card game, Grill set). `cases_test.sql` checks them (33 checks now).

## What was left out, and why

- **Builds 6 and 7, and every screen**: Part B's. Nothing in this part changes a screen or a word.
- **The chip-in's state on a wish**: "Not yet" (bday-3).

## Schema changes

`20261218190000_birthday_wishlist.sql`: new tables `wishlist_items`, `wishlist_claims`; new functions `plan_wishlist`, `claim_wish`, `unclaim_wish`, and the trigger functions `wishlist_place_item`, `wishlist_drop_claims_on_leave`, `wishlist_follow_profile`. Triggers on `memberships` (leaving) and `profiles` (deleted account). No `app_config` key. New errors: RD088 `wish_not_found`, RD089 `wish_taken`; the next free code is RD090 (taken by bday-3, agreed with its server thread). bday-3's migration is dated after this one (`20261218200000`).

## Decisions made along the way

Defaults Caleb can change:

- **A1** (default, waiting on Caleb): **a wish's name is optional**, as Santa's links are, so Part B can reuse Santa's add sheet (Decided 2); a wish with no name shows its site, as Santa's tiles do. The board draws every wish with a name.
- **A2** (default): **the owner writes their list straight to the table**, as Santa's wish list is written; row-level security and column grants keep it to their own rows and to `name` and `url`. Friends never read the table: only `plan_wishlist`.
- **A3** (default): **friends can claim through the plan's 7 days after**, not only before the day, since the plan says friends see the list "during the plan (the 14 days and the 7 after)".
- **A4** (default, waiting on Caleb): **a friend who leaves the group loses their claims on its plans**, so those wishes read open again; otherwise a claim would stay Taken with nobody able to undo it. Nobody is told.
- **A5** (default): **an eleventh link is refused as a check violation** (`23514`, constraint `wish_links_max_count`), as Santa's links are, so the app reads it as `refused` and no new error code is spent.
- **A6** (default): **`plan_wishlist` says RD086 for a plan the caller can't see**, rather than returning nothing, so "Priya hasn't added any yet" (no rows) never shows for a plan that isn't theirs to see.
- **A7** (default): **Undo on someone else's claim, or on none, does nothing and says nothing**, so a stale screen's Undo never errors; only the claimer's own claim goes.
- **A8**: the plan says the "Design:" commit **moves** Motion 20 under the piece. Motion 20 was built in Sprint 12 for the bring list, so it keeps its Sprint 12 row and is listed under "Birthday piece 2" too (`index.json` gives it both). Moving it out would make `test/docs/december_boards_test.dart` lose its sprint.
- **A9**: the models, the failure and the provider sit in `data/` with the interface, so this part owns the whole contract and Part B owns everything else in `lib/features/birthday/wishlist/`.
- **A10** (default): **no rate limit** on adding or claiming: ten links per person and one claim per wish per plan are the most anyone can write.
- **A11**: the fake's rule for seeing a plan is simpler than the server's (the plan is known to it and isn't the caller's own). The group and window rules are proved by the database tests.

## Names added or changed

Tables `wishlist_items`, `wishlist_claims`. Server functions `plan_wishlist`, `claim_wish`, `unclaim_wish`, `wishlist_place_item`, `wishlist_drop_claims_on_leave`, `wishlist_follow_profile`. All in `docs/names.json`. The definer function list in `supabase/tests/crew_access_test.sql` names the five new definer functions (bday-3 adds its own beside them: the join keeps both).

## For the other parts

- **Part B**: read through `wishlistRepositoryProvider` (`data/wishlist_repository_provider.dart`); test with `FakeWishlistRepository` (`test/support/fake_wishlist_repository.dart`). `.boards()` is V2BdayWish and V2BdayWishMine: Priya's five on `BdayPeople.priyaPlan` with the Cookbook taken and the Film camera Caleb's, and Caleb's three. The wish ids are in `BdayWishes`.
  - `forPlan(planId)` is the plan's Wishlist row and the friend's wishlist: the row's "5 things · 2 taken" is its length and the count whose state isn't `open`; an empty list is "Priya hasn't added any yet."
  - `Wish.site` is the tile's second line. Santa's add sheet returns a `WishLink(url, name)`; pass its `url` and `name` to `add`.
  - Problems: `planNotFound` (closed or not yours to see), `wishNotFound` (removed meanwhile), `taken` (someone claimed it first: show Taken), `refused` (bad link or name, or the eleventh), `unreachable`. The limits are Santa's (`SantaLimits.links`, `linkName`, `linkUrl`).
- **The join**: `docs/names.json`, `design/INDEX.md`, `design/index.json` and `crew_access_test.sql` also change in bday-3's server part; keep both sides, bday-2's section first.

## Known bugs and rough edges

None known.

## Done-when checks

- **2: passed**, in `supabase/tests/wishlist_access_test.sql` (87 checks), as Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, signed out and with no caller: the owner can't read any claim (plan_wishlist and the claims table, on and after the day); friends read only open, taken or yours, and their own claims only; members of another group, no group, a plan not open yet or closed get RD086; only the claimer undoes a claim.
- **4: passed**, same file: Alex's wish claimed in The Usuals reads open in Book Club's plan for her birthday, and the other way round.
- **1 (the server side): passed**, same file: add, change and remove your own; the eleventh refused; bad links and names refused; you can't touch anyone else's list or move a link.
- **5 (the server side): passed**, same file: the owner's own rows read exactly the same after claims as before.
- **`/rls-audit`** on the migration: every check in scope passes (run on the scratch Postgres).

## Phone steps

None for this part on its own: no screen reads the wishlist until Part B. Once joined, the seed has the case: sign in as Jordan or Sam and open Priya's plan in The Usuals to see her five wishes with two taken (Sam sees the Film camera as his); sign in as Sam to see his own three on his profile.

## Checks

On this branch, with Flutter 3.50.3:

- All 101 database test files pass on a scratch Postgres with pgTAP (`/mnt/project-files/tools/scratch-db/`), and `supabase/seeds/cases_test.sql` passes (33 checks).
- `flutter test test/features/birthday`: 56 passed (the new `supabase_wishlist_repository_test.dart` and `fake_wishlist_repository_test.dart` among them). `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean.
- The full Flutter suite and CI run on the join's pull request.
