# Birthday piece 3 · Part C · The chip-in's mark on a wish

Built Dec 18, 2026 on `bday-3/wish-mark`, from `docs/sprints/bday-3-plan.md` (approved by Caleb on Dec 17, 2026), Part C. No pull request of its own: the join brings it into `dev` in "Birthday 3 · The gift chip-in".

The close folds this note into `docs/sprints/bday-3.md`.

## How the branch was cut

The plan says C starts after A and B are pushed and `bday-2` is merged into `dev`, but not what to cut from. It is `dev` at `51f016b` (PR 127, `bday-2`, merged), with `bday-3/server` at `6b6447c` merged in (`255f860`), then `bday-3/screens` at `f753ffa` (`e8c4959`). Those two merges did the text conflicts both part notes list, so the join can take this branch as A, B and C together:

- `design/INDEX.md`: both pieces' sections, `bday-2`'s first. Sprint 23's screen table, emptied by both, is gone; its Motion 27 row stays.
- `design/index.json`, `docs/names.json`, the spec: both pieces' rows, `bday-2`'s first.
- `supabase/seeds/cases.sql` and `cases_test.sql`: both seeds, in their own blocks, and both tests (36).
- `supabase/tests/crew_access_test.sql`: the definer list has both pieces' functions, in order.
- `plan_rows.dart`: Group card, Wishlist, Gift chip-in; `birthday_seams_test.dart` and `chip_in_screens_test.dart` expect 3 rows.
- `test/support/app_harness.dart`: takes both `wishlists:` and `chipIns:`.
- `app_en.arb`: both pieces' strings (B's 59 after `bday-2`'s and `bday-1`'s), l10n made again.

## What was built

Builds 8 and Done when 6.

- **The server** (`supabase/migrations/20261218210000_wishlist_chip_in_mark.sql`): replaces `bday-2`'s `plan_wishlist` and `claim_wish`, same signatures. A wish whose link is the plan's chip-in's link reads `chip_in`, ahead of open, taken and yours, to every friend in the plan; `claim_wish` refuses it with RD089 `wish_taken`. The match is Decided 8's: both links trimmed and lower-cased, without `http://` or `https://`, a leading `www.` or trailing slashes. No link on the chip-in, no match. Only the same plan's chip-in counts.
- **The phone**: `WishState.chipIn` (`data/wishlist_models.dart`, read from `chip_in` in `supabase_wishlist_repository.dart`). The tile's end (`wish_tile_end.dart`) reads "The group's chip-in" in `label` and `text-muted`, as `V2BdayWish` draws it, in place of Claim; a tap opens the chip-in over the plan in the same tab (`chipInLocation`, from `friend_wishlist_page.dart`). Undo and the mark share one small text button there. A screen reader hears "The group's chip-in for Stand mixer. Opens the chip-in."
- **The plan's Wishlist row** (`wishlist_row.dart`) doesn't count the chip-in's gift as taken, as `V2BdayPlan` reads ("5 things · 2 taken" beside the chip-in's mixer).
- **Strings:** `wishlistGroupChipIn`, `wishlistGroupChipInLabel`, at the end of `app_en.arb`.
- **Seeds:** Sam's seeded chip-in already has the link of Priya's Stand mixer wish, so the mixer reads "The group's chip-in" on the local stack; `cases_test.sql` now expects that, and `cases.sql`'s header says so.
- **Fakes:** `FakeWishlistRepository.chipInLinks` (per plan) and `FakeWishlistRepository.withChipIn()` (the board's case: the Stand mixer); the fake keeps the server's match (`giftLinkKey`) and refusal. `pumpWishlist` takes `planRoutes`, for the chip-in's stand-in.

## What was left out, and why

- **The chip-in's route in the app.** Until the join nests `chipInRoute()` under the plan (Part B's note, item 1), a tap on the mark has nowhere to go in the app. The test pushes to a stand-in at the same path.
- **Board shots.** `test/board_shots/bday_2_shots.dart` still makes `V2BdayWish` from `FakeWishlistRepository.boards()`, the mixer open. The join can switch it to `.withChipIn()` so the shot matches the board, and list it under "Look changes".
- **The plan page's goldens.** Six `friends_golden_test.dart` goldens (`bday_plan`, `bday_plan-largest`, `bday_plan_after`, light and dark) fail on this branch, from B's Gift chip-in row reading "Couldn't load the chip-in" there: `test/features/birthday/friends/friends_kit.dart` doesn't override `chipInRepositoryProvider`. Part B's note gives both to the join (items 5 and 6). Nothing from Part C is in those pictures.

## Schema changes

`plan_wishlist` and `claim_wish` replaced (new state `chip_in`; RD089 also for the chip-in's gift). No new table, function, error code or `app_config` key; the next free code is still RD094.

## Decisions made along the way

Defaults Caleb can change:

- **C1: the mark wins over a claim.** A wish someone had claimed before the chip-in started reads "The group's chip-in" to everyone, its claimer too, with no Undo. The claim is kept, unseen, and shows again if the chip-in is cancelled or its link changes.
- **C2: the match also ignores case and spaces** at either end, and `http://` as well as `https://` (Decided 8 names "https://", "www." and a trailing slash). A path differing only by case is taken as the same gift.
- **C3: a claim on the chip-in's gift is refused as `wish_taken`** (RD089), not a new code, so the phone reads the list again and shows the mark, with bday-2's "Someone else claimed that one first." toast.
- **C4: the mark opens the chip-in,** as the board links it, in the tab the wishlist is in.
- **C5: the Wishlist row's "taken" counts claims only,** not the chip-in's gift, as `V2BdayPlan` reads.

## Names added or changed

None in `docs/names.json`.

## For the other parts

The join:

1. Take this branch: it already has A and B merged with `dev` (above).
2. Nest `chipInRoute()` under the plan (Part B's item 1); the mark's tap then opens the chip-in.
3. Override `chipInRepositoryProvider` in `friends_kit.dart` and make the plan page's goldens and board shots again (Part B's items 5 and 6).
4. Optionally make `V2BdayWish`'s board shot from `FakeWishlistRepository.withChipIn()`.
5. `test/features/birthday/friends/failures/` is committed in `dev` (from `bday-2`'s join, `016904a`); a golden run rewrites it. Left alone here.

## Known bugs and rough edges

- The mark's text sits in a box at least `tap-min` wide, as Undo's does, so it lines up with the tile's other ends.

## Done-when checks

6. **Passed:** `supabase/tests/wishlist_chip_in_mark_test.sql` (31 checks: as Sam, Jordan, Riley, Casey and Taylor; Alex, the birthday person, Morgan and signed out refused; the link typed without https or www, with a trailing slash; a claim kept under the mark; another group's chip-in; the link changed, taken off, and the chip-in cancelled) and `test/features/birthday/wishlist/wish_chip_in_mark_test.dart` (11).
7. (this part's share) **Passed:** the largest text on a small phone (`wish_chip_in_mark_test.dart`), goldens `bday_wish_chip_in` light and dark, usual and largest.

## Phone steps

For the join's pull request, on the local stack (seeded):

1. Sign in as Jordan. Open Priya's birthday plan from Crew, then Wishlist. The Stand mixer reads "The group's chip-in", with no Claim; the Wishlist row reads "5 things · 2 taken".
2. Tap "The group's chip-in": the chip-in opens over the plan (Sam's stand mixer).
3. Sign in as Sam, open the chip-in, tap the pencil and clear the link; save. Back on Priya's wishlist the Stand mixer reads Claim again.

## Checks

On this branch, with Flutter 3.50.3:

- All 103 database test files pass on a scratch Postgres with pgTAP (`/mnt/project-files/tools/scratch-db/`), and `supabase/seeds/cases_test.sql` passes (36).
- `flutter analyze`: no issues. `python3 scripts/check_all.py`: clean.
- `flutter test test/features/birthday test/docs test/app_test.dart`: 344 passed, 6 failed, the plan page goldens above (the join's).
