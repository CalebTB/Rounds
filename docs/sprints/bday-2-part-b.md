# Birthday piece 2 · Part B · The screens

Built Dec 18, 2026 on `bday-2/screens`, from the approved `docs/sprints/bday-2-plan.md` (approved by Caleb on Dec 17, 2026), Part B. The branch is cut from Part A's first commit (`5310353`, on `dev` `f773c9a`), as the plan says: `WishlistRepository`, its Supabase side and `FakeWishlistRepository` were there. Part A's migration is built beside it. Both reach `dev` through the join's pull request, "Birthday 2 · The wishlist", which waits for bday-1's card pull request.

The close folds this note into `docs/sprints/bday-2.md`.

## What was built

The app half of Builds 1 to 3, 5 to 8, and Done when lines 1, 3, 5, 6 and 7 (all but the Home card's words, which need bday-1's join; see "For the join").

- **Your wishlist** (`lib/features/birthday/wishlist/yours/your_wishlist.dart`, V2BdayWishMine): on your profile after How friends pay you (`lib/features/you/you_page.dart`, one widget). "YOUR WISHLIST", the links as Secret Santa's link tiles (`AppLinkTile`) two per row with a cross each, "Add a link" (`AppAddTile`) at the end, and the footnote. Add a link goes once the list has `wish_links_max_count` links; the server refusing an eleventh says so in a toast. A tap on a tile opens the sheet that changes its link and name (`wish_link_sheet.dart`, Secret Santa's Add a link sheet with the fields filled in). A removal shows at once and comes back with a Retry toast if it didn't save. Nothing shows while the list is first read; a failed read says so with Try again.
- **A friend's wishlist** (`friend/`, V2BdayWish): "Priya's wishlist", the board's line, and each wish as a tile with Claim, Taken (no name) or "You're getting this" with Undo. A tap on the tile opens its link (Secret Santa's `openWishLink`). Claim and Undo show at once and save behind; Motion 20 is the bring list's (`BringLineFade`: the old end sinks, the new rises; Claim squeezes; success haptic on Claim, light on Undo; Reduce Motion fades). A claim a friend got to first reads the list again, shows Taken and says "Someone else claimed that one first."; a wish removed meanwhile drops out with "That one isn't on the list any more."; anything else puts the tile back with a Retry toast. No wishes: "Priya hasn't added any yet." A closed plan shows the way back; a failed first read, Try again. Pull down and coming back to the app read it again.
- **The plan's Wishlist row** (`wishlist_row.dart`, V2BdayPlan, V2BdayPlanAfter): its line in `lib/features/birthday/plan/plan_rows.dart`. "Wishlist" over "5 things · 2 taken" (yours counted among the taken), before and after the day; "Priya hasn't added any yet." with none. It opens the wishlist inside the plan's tab and shows a claim made there at once (both read `shownPlanWishlistProvider`).
- **The route** (`wishlist_route.dart`): `birthdayWishlistPath(tabRoot, planId)` is the plan's path plus `/wishlist`; `birthdayWishlistRoute()` is the route for it, kept in the feature's own folder so `app_routes.dart` and `app_tabs.dart` stay untouched (see "For the join").
- **State** (`state/`): `myWishlistProvider`, `planWishlistProvider(planId)`, and two controllers that hold changes in flight and drop them whenever the list is read again.
- **The heads-up push's words** (Builds 7): `pushBirthdayHeadsUpBody` is the board's "There's a card to sign and a wishlist to look at. Priya can't see any of it." `push_words.json` re-exported; `send_pending_birthday_test.ts` expects the new words (Deno, 8 passed).
- **The icon**: `AppIcons.wishlist` (`assets/icons/wishlist.svg`, the plan row's list, path for path from V2BdayPlan).
- **Tests** in `test/features/birthday/wishlist/` (28, on fakes, plus 12 goldens: the friend's wishlist, your wishlist's section and the plan row, light and dark, usual and largest on a small phone). `test/support/app_harness.dart` now overrides `wishlistRepositoryProvider` with `FakeWishlistRepository` (empty unless a test passes `wishlists:`), since your profile reads it. The seam test in `birthday_seams_test.dart` now expects two plan rows.

## Look changes

Your profile gains Your wishlist, so four shipped goldens were made again: `test/goldens/light/MvpYou.png`, `test/goldens/dark/DarkYou.png`, `test/goldens/light/V2You.png`, `test/goldens/dark/DarkV2You.png`. Each shows "YOUR WISHLIST", Add a link and the footnote between How friends pay you and the group rows; nothing else moved.

## What was left out, and why

- **The Home heads-up card's words** (Builds 7's second line). Its string, `birthdayHomeHeadsUpLine`, and the bell row's `inboxBirthdayHeadsUp` exist only on bday-1's Part B branch, not on this one. The join puts them in (below).
- **The full-screen board shots** (V2BdayWish, V2BdayWishMine, V2BdayPlan with the row) and `docs/built-boards.json`: the join's, with the tab bar and everything in (bday-1 Decided 17).
- **"The group's chip-in"** on a wish: bday-3. The Stand mixer reads Claim here.

## Decisions made along the way

Defaults Caleb can change:

- **B1** (default): **a tap on one of your own tiles opens "Change this link"**, the Add a link sheet with the link and name filled in and a Save button. The board draws no way to change a link and Builds 1 asks for one; on Secret Santa a tap opens the link instead. Your own link can still be opened from a friend's view only.
- **B2** (default): **no mint fill on a claimed wish.** Motion 20 fills the bring list's tile mint; V2BdayWish draws "You're getting this" on a plain tile, and the board wins for look. The end's hand-over, press and haptics are Motion 20's.
- **B3** (default): **"You're getting this" and Undo go on two lines when they don't fit side by side**, as they do in a half-width tile with the test font; on an iPhone in SF they fit on one, as the board draws.
- **B4** (default): **the sheet's words** the boards don't draw: "Add a link" / "Copy it from the store's page. Friends tap the tile to open it." / "Add link"; "Change this link" / "Save". The field labels and link errors are Secret Santa's strings.
- **B5** (default): **toasts**: "Someone else claimed that one first." and "That one isn't on the list any more." (nothing to tap); "Couldn't save your claim." and "Couldn't save your wishlist." with Retry; "That link can't go on your wishlist." when the server refuses one.
- **B6** (default): **your wishlist shows nothing while it is first read**, as Birthday cards do, and then appears with the list. A failed read shows the heading, "Couldn't load your wishlist." and Try again.
- **B7** (default): **the plan row's line counts your own claims as taken** ("5 things · 2 taken" on the board, where one of the two is Caleb's Film camera).
- **B8:** Decided 2 says the tiles and sheet reuse Secret Santa's. The tiles (`AppLinkTile`, `AppAddTile`, `AppTileGrid`) were already shared in `lib/core/widgets/tile/`. Santa's sheet can't open with a link filled in, so `wish_link_sheet.dart` is its own sheet built the same way from Santa's checks (`checkLink`, `tidyLinkName`) and words. No Santa file changed. Motion 20 reuses `lib/features/bring/widgets/bring_tile_motion.dart` unchanged.

## Names added or changed

No table or server function. New strings `wishlist*` (31, after Secret Santa's link strings in `app_en.arb`), and `pushBirthdayHeadsUpBody`'s words. New icon `AppIcons.wishlist`.

## For the join

- **Nest the wishlist under the plan's route**: in `lib/core/navigation/app_tabs.dart`, `_birthdayPlanPage`'s `routes` becomes `[birthdaySignRoute(), birthdayWishlistRoute()]` (import `lib/features/birthday/wishlist/wishlist_route.dart`). The row pushes `birthdayWishlistPath(tab.root, plan.id)`, the same way the Group card row pushes signing. The join may move the path into `AppRoutes` beside `birthdaySign` if it prefers.
- **Home's heads-up line** (Builds 7, Done when 7; bday-3's Decided 7 keeps the chip-in from bday-2 on): set `birthdayHomeHeadsUpLine` to "Sign the card, look at the wishlist or chip in on a gift. {name} can't see any of it." (V2BdayHome) and its note, and remake Home's heads-up goldens (`bday_home_heads_up*`). The bell row `inboxBirthdayHeadsUp` should follow the push: "{name}'s birthday is in 2 weeks. There's a card to sign and a wishlist to look at." `birthdayHomeHeadsUpSignedLine` ("You signed the card. …") isn't drawn on a board; leave it unless Caleb says otherwise.
- **`you_page.dart`**: bday-1 Part E adds Birthday cards before How friends pay you; this part adds Your wishlist after it. The two merge without touching each other; the class's doc comment can add "Your wishlist (`YourWishlist`)" after How friends pay you once both are in.
- **`app_en.arb`**: the new strings sit after `santaLinkOpenFailed`, away from bday-1's; `flutter gen-l10n` after the merge. The four You goldens above may need making again with Birthday cards in.
- **Board shots**: add V2BdayWish, V2BdayWishMine (Caleb's three links) and the plan's rows to bday-2's shot file, with `FakeWishlistRepository.boards`.
