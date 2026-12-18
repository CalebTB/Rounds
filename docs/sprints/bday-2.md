# Birthday piece 2 · The wishlist

Dates: Dec 18, 2026. Status: built and merged into `dev`; waiting on Caleb's phone steps. A piece has no sprint tag: it ships in a release once Caleb has checked it on phones. **It ships in 1.6.0** with the rest of Birthday autopilot (Caleb, Dec 18: "the birthday will be the last thing we ship with 1.6.0 and 1.6.1 for android").

Plan: `docs/sprints/bday-2-plan.md`, approved by Caleb on Dec 17, 2026 ("approved", 12:09 AM Central), with its Decided list as written. The second of Birthday autopilot's three pieces (`bday-1` the card is closed; `bday-3` the gift chip-in is being built). Parts: A (`bday-2/server`, head `5e725c1`) and B (`bday-2/screens`, head `edb79eb`) joined on `bday-2/wishlist` and merged in [PR 127](https://github.com/CalebTB/Rounds/pull/127) "Birthday 2 · The wishlist" (Dec 18, about 4:03 PM Central), after Caleb tried it on an iPhone 17e simulator against the seeded local stack. Part notes: [A](bday-2-part-a.md), [B](bday-2-part-b.md). The close is on `bday-2/close`. Phone steps: [`bday-2-phone-steps.md`](bday-2-phone-steps.md).

## What was built

From the boards `V2BdayWishMine`, `V2BdayWish`, the Wishlist row of `V2BdayPlan` and `V2BdayPlanAfter`, the "Your wishlist" section of `V2BdayYouCards`, and the heads-up words of `V2BdayHome` and `V2BdayPush`, light and dark, with Motions 10 and 20 (Motion 20 is the bring list's, reused unchanged).

- **Part A · The server:** migration `20261218190000_birthday_wishlist.sql` (below); `WishlistRepository` with its Supabase side, models, failures and provider in `lib/features/birthday/wishlist/data/`, and `FakeWishlistRepository`; the seeds (Priya's five wishes on her open plan in The Usuals, the Film camera claimed by Sam and the Cookbook by Marcus; Sam's three), checked by `supabase/seeds/cases_test.sql` (33); the plan committed, the "Design:" index change and the spec rows ("Caleb's edit").
- **Part B · The screens:** Your wishlist on your profile after How friends pay you (`yours/`), Secret Santa's shared link tiles two per row with a cross, Add a link until `wish_links_max_count`, a tap opening "Change this link"; a friend's wishlist (`friend/`) with Claim, Taken (no name) and "You're getting this" with Undo, Motion 20 on Claim and Undo with haptics and Reduce Motion's fade; the plan's Wishlist row ("5 things · 2 taken", or "Priya hasn't added any yet."); the heads-up push's words; the `wishlist` icon.
- **The join:** `birthdayWishlistRoute()` nested under the plan's route in `app_tabs.dart`; Home's heads-up line ("Sign the card, look at the wishlist or chip in on a gift. Priya can't see any of it.") and the heads-up bell row ("…There's a card to sign and a wishlist to look at."); board shots for `V2BdayWish` and `V2BdayWishMine` (`test/board_shots/bday_2_shots.dart`, in `docs/built-boards.json`, not shipped); bday-1's plan and You-cards shots remade with the wishlist in.
- **The close:** the golden-failure images two joins had committed by mistake (104 in `test/board_shots/failures/`, 24 in `test/features/birthday/friends/failures/`: the diffs Flutter writes beside a failing golden, not goldens) are removed, and `.gitignore` ignores `**/failures/` so they can't come back. No code change.

## What was left out, and why

- Everything on the plan's "Not yet" line: the chip-in's state on a wish (`bday-3`'s Part C), prices, notes or photos on a wish, affiliate links, sharing your list outside a plan, a push when someone claims. The close's review found none built.
- **Goldens for `V2BdayPush`:** its words changed, but it draws the lock screen and keeps its mock (`docs/board-shots.md`); the words are checked by `send-push`'s tests.
- **No "Tour:" line.** The plan was written before tour-1's rule 13; it counts as "no change", and the review found nothing that moves a stop or beats one in `docs/tour-pick.md`.

## Schema changes

`supabase/migrations/20261218190000_birthday_wishlist.sql` (Part A):

- Tables `wishlist_items` (owner, name, link, position; one list per person for every group, up to 10, Secret Santa's link and name rules) and `wishlist_claims` (plan, wish, claimer; one claim per wish per plan). Row-level security on both: the owner reads and writes their own items (`name` and `url` only); a friend reads only their own claims on a plan they see; nobody writes claims from the phone.
- Server functions `plan_wishlist` (a plan's wishes, each `open`, `taken` or `yours` for the caller, never who), `claim_wish`, `unclaim_wish`; trigger functions `wishlist_place_item` (order and the cap), `wishlist_drop_claims_on_leave`, `wishlist_follow_profile`. Removing a wish removes its claims (a foreign key), telling nobody.
- Friends see a list only through bday-1's `sees_birthday_plan`: active members of the plan's group, not the birthday person, from 14 days before until 7 after.
- Errors `RD088` `wish_not_found`, `RD089` `wish_taken`. `RD090` on are bday-3's. No `app_config` key: the limits reuse `wish_links_max_count`, `wish_link_name_max_length`, `wish_link_url_max_length` (Decided 3).

## Decisions made along the way

Each part's decisions keep their numbers and are in its note with their reasons. PR 127's "Decided" lists the ones a person sees.

- **A1 to A11:** a wish's name is optional, as Santa's, and a nameless one shows its site (A1); the owner writes straight to the table, held by row-level security and column grants (A2); friends can claim through the 7 days after (A3); a friend who leaves the group loses their claims there, quietly (A4); the eleventh link is a check violation read as `refused` (A5); `plan_wishlist` says `RD086` for a plan the caller can't see, so "hasn't added any yet" never shows for one (A6); Undo on someone else's claim does nothing and says nothing (A7); Motion 20 stays under Sprint 12 and is listed under `bday-2` too, rather than moved (A8); models, failure and provider sit in `data/` (A9); no rate limit (A10); the fake's plan rule is simpler than the server's (A11).
- **B1 to B8:** a tap on your own tile opens "Change this link" (B1); no mint fill on a claimed wish, as the board draws (B2); "You're getting this" and Undo go on two lines when they don't fit (B3); the sheet's words (B4); the toasts (B5); your wishlist shows nothing while first read (B6); the plan row counts your own claim as taken (B7); the shared tiles and Santa's checks reused, with a sheet of its own; no Santa file changed (B8).
- **The join:** Home's line is the board's, with "chip in on a gift" (bday-3's Decided 7), before bday-3 ships.
- **The close:** C1, golden-failure images out of git and ignored (above). Caleb can say if he wants them kept.

## Names added or changed

In `docs/names.json`: tables `wishlist_items`, `wishlist_claims`; server functions `plan_wishlist`, `claim_wish`, `unclaim_wish`, `wishlist_place_item`, `wishlist_drop_claims_on_leave`, `wishlist_follow_profile`. In code, `lib/features/birthday/wishlist/` (`WishlistRepository`, `SupabaseWishlistRepository`, `Wish`, `WishState`, `PlanWish`, `WishlistProblem`, `wishlistRepositoryProvider`, `YourWishlist`, the friend's wishlist and its tiles, `birthdayWishlistRoute()`, `myWishlistProvider`, `planWishlistProvider`), the icon `AppIcons.wishlist`, and the `wishlist…` strings (31).

## Known bugs and rough edges

- **Undo sits a few points right of the line above it** when "You're getting this" and Undo wrap to two lines (seen on the simulator, Dec 18). The reason is in `friend/wish_tile_end.dart`: Undo's word is centred in a tap box at least `tapMin` (44) wide, so a word narrower than 44 is indented by half the difference. Open question: left-align it in its box.
- **Removing your own link** happens at once, with no confirm and no Undo; any claims on it go too, telling nobody (Builds 8). Open question.
- **Home's line promises the chip-in** ("or chip in on a gift") before `bday-3` is in. Since all of Birthday autopilot ships in 1.6.0, that is fine if `bday-3` makes it; if 1.6.0 went without it, the line would be "Sign the card or look at the wishlist." Open question.
- **Not from this piece:** Settings says "See what came in Rounds 1.6." (`whatsNewVersion` in `lib/features/whats_new/release_cards.dart`) while its footer reads 1.5.1 (`AppConfig.versionName`, `pubspec.yaml` `1.5.1+2`). Both are as `dev` stands until 1.6.0's release prep raises the version; noted, not changed.
- **From the access audit, low, not must-fix:** `wishlist_place_item()` isn't revoked from `service_role` as the other two trigger functions are (a direct call of a trigger function is refused anyway); claims stay in the table, hidden, once a plan closes.

## Done-when checks

From the plan. "Passed" means the tests or checks named ran green on `dev` at `51f016b` (GitHub CI on the merge of PR 127, and PR 127's own CI at `016904a`: names and references, analyze and the full test suite in eight parts, migrations and access tests, Edge Function tests, the Android build) and in this close's local checks (below); "phone" means only the phone steps can show it, and those are Caleb's.

1. Passed: Part B's `your_wishlist_test.dart` (add, change, remove, Add a link gone at ten, the server's refusal) and the `V2BdayWishMine` goldens, light and dark; the eleventh refused in `wishlist_access_test.sql`. Tried on the simulator (Dec 18). Phone step 1.
2. Passed: `wishlist_access_test.sql` (87 checks, as Sam, Jordan, Alex, Riley, Casey, Morgan and Taylor, signed out and with no caller), and the close's `/rls-audit` (below).
3. Passed: `friend_wishlist_test.dart` (Claim with Motion 20, "You're getting this" with Undo, Taken with no name) and the `V2BdayWish` goldens; the access test for no name. Tried on the simulator (Sam claimed and undid; Jordan saw Taken with no name). Phone steps 2 and 3.
4. Passed: `wishlist_access_test.sql` (Alex's wish claimed in The Usuals reads open in Book Club's plan, and the other way round) and the audit's own second plan. Phone step 4.1.
5. Passed: the access test (the owner's rows read the same after claims; the owner reads no claim before, on or after the day) and the audit. Phone step 3.3.
6. Passed: `wishlist_row_test.dart` ("5 things · 2 taken", "Priya hasn't added any yet.") and the `V2BdayPlan` and `V2BdayPlanAfter` goldens. Tried on the simulator. Phone steps 2.1 and 6.1.
7. Passed: `send_pending_birthday_test.ts` and `wishlist_words_test.dart` (the push's words), `friends_before_the_day_test.dart` (Home's heads-up line) and the `V2BdayHome` goldens. Tried on the simulator (Home's line). Phone step 4.2.
8. Passed: every screen at the largest text size on a small phone, light and dark (Part B's goldens); the board goldens are in and listed in `docs/built-boards.json`; `flutter analyze`, `scripts/check_all.py`, the database tests and GitHub CI pass (below). On a real phone: phone step 6.2.

**The close's checks**, on `bday-2/close` = `dev` at `51f016b`, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean (names, references, 2,147 Dart files, release guards, push words, 217 built boards, 9 tour stops), before and after removing the failure images.
- `flutter analyze`: no issues.
- Database tests on a scratch Postgres 16 with pgTAP: 101 of 101 files pass (4,591 tests), and the seed check `supabase/seeds/cases_test.sql` passes (33).
- The full Flutter suite: GitHub CI on `dev` at `51f016b` (Caleb's Dec 13 rule: full suites on GitHub).
- **`/rls-audit`** (the `rls-auditor`, on the two tables and every new function, about 120 probes on a copy of the seeded database, as the seven test people, Priya, Marcus, signed out and with no caller): every check in scope passes, nothing must-fix. It confirmed: the owner never reads a claim, before, on or after the day; friends read only open, taken or yours; people outside the group, with only an invite, or signed out get `RD086` or nothing; nobody writes claims directly or another person's wish, or changes owner, order or times; the cap of 10 and the link and name rules hold; the window's edges open and close the list; only the claimer undoes; a claim in one group's plan reads open in another's; leaving, deleting an account and removing a wish take their claims. Not tested there: two people claiming at the same moment (phone step 3.4), the HTTP layer, Secret Santa (outside this piece; its tests pass). Its two low notes are under Known bugs.
- **Review** (the `reviewer`, over the piece against the plan): one must-fix, the committed failure images, fixed on this branch. Nothing from "Not yet" built; no Builds line missing; the parts' edits don't collide; both boards have goldens and entries; no `TourAnchor` moved and nothing beats a stop; no hardcoded values, fixed sizes or Supabase calls in widgets; every file under 160 lines; Motion 20 reused with Reduce Motion's fade.

## Where the next piece picks up

1. `bday-2-phone-steps.md` on a real iPhone and Android phone against staging, best run with `bday-1-phone-steps.md` and the same plan.
2. `bday-3` (the gift chip-in): its join resolves the plain-text conflicts with this piece (`design/INDEX.md`, `index.json`, `docs/names.json`, the spec, `crew_access_test.sql`) and its Part C (`bday-3/wish-mark`) adds the chip-in's state on a wish's tile. Then its close, and the Birthday autopilot deep dive moves to Notion's "9 Archive".
3. 1.6.0's release prep, with all of Birthday autopilot in it (Caleb, Dec 18): the gate migration to "1.6.0", and the open questions above settled.
