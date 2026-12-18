# Birthday piece 2 · The wishlist · the plan

**Approved by Caleb on Dec 17, 2026** ("approved" in the thread "Plan the Birthday autopilot build", 12:09 AM Central), with the Decided list as written.

Written on Dec 16, 2026 (about 7 PM Central), in the thread "Plan the Birthday autopilot build", beside `bday-1-plan.md`, from the same sources: the approved deep dive (Notion, "Birthday autopilot deep dive"), the canvas **Rounds · Birthdays** at version `1797467484-3a8d`, the set 7 build notes (`docs/plan/v2-screen-build-notes.md`, approved Dec 6), Sprint 23 in `docs/plan/sprint-plan.md`, and `dev` at `1df9281`. No changes asked for since Dec 6 touch the wishlist.

**What it depends on.**

- **`bday-1`'s server part merged into `dev`** ("Birthday 1 · The server"): the wishlist's claims belong to a birthday plan. That is the only wait. It can then be built at the same time as `bday-1`'s screen parts and `bday-3`.
- **`bday-1`'s plan page** (`lib/features/birthday/plan/plan_rows.dart`), for its row. If `bday-1`'s card pull request isn't merged when this piece starts, Part B builds its row against `bday-1`'s groundwork commit and the join merges `dev` once that pull request is in. Its file names are `bday-1`'s as merged; if `bday-1` changed one, this piece uses the merged name.
- **No open pull request** otherwise (Sprint 18's PRs 116 and 117 are `web/` only).

## The piece

**Goal:** everyone can keep a short wishlist of links on their own profile. During a friend's birthday plan, friends open it from the plan and claim one so nobody doubles up. A claimed wish reads Taken to friends, with no name on it, and never changes for its owner.

**Needs first:**

1. This plan approved. Approving it says yes to the "Design:" commit that moves `V2BdayWish`, `V2BdayWishMine` and Motion 20 under "Birthday piece 2 · The wishlist" in `design/INDEX.md` (the boards are already in `design/`), and to the spec rows for the two new tables ("Caleb's edit").
2. `bday-1`'s server pull request merged into `dev`.

**Screens:**

| Screen | Board |
| --- | --- |
| Your profile, with a wishlist | `V2BdayWishMine` (Dec 6), and the "Your wishlist" section of `V2BdayYouCards` |
| A friend's wishlist | `V2BdayWish` (Dec 6) |
| The plan's Wishlist row | `V2BdayPlan`, `V2BdayPlanAfter` |

**Builds**

1. **Your wishlist** (`V2BdayWishMine`): on your own profile, after "How friends pay you" (after Birthday cards when you have any, as `V2BdayYouCards` draws), "Your wishlist": link tiles with a name and the link's site, Add a link, and "Friends can claim one before your birthday. You never see who claimed what." Up to 10 links, each a name and a link, the same limits as Secret Santa's wish links. Add, change and remove are yours any time.
2. **One list per person, for every group.** Friends see it only from a birthday plan, during the plan (the 14 days and the 7 after). It is not on your member profile the rest of the year (Dec 6).
3. **A friend's wishlist** (`V2BdayWish`), from the plan's Wishlist row: "Priya's wishlist", "Claim one so nobody doubles up. Priya never sees who claimed what.", then each wish with Claim, Taken, or "You're getting this" with Undo. A tap on the tile opens the link. Claiming plays Motion 20.
4. **Claims belong to the plan,** so to one group and one birthday: friends in another group see their own claims, and next year's plan starts with nothing claimed. One claim per wish per plan.
5. **Hidden by the server.** The owner can never read a claim, before, on or after the day. Friends read whether a wish is taken, never by whom, except their own.
6. **The plan's Wishlist row:** "Wishlist · 5 things · 2 taken" (before and after the day), opening the friend's wishlist. With no wishes: "Priya hasn't added any yet."
7. **The words `bday-1` held back come back:** the heads-up push and Home card say "There's a card to sign and a wishlist to look at." and "Sign the card, look at the wishlist or chip in on a gift." once this piece ships (the chip-in part of the second follows `bday-3`'s Decided 7).
8. **Removing a claimed wish** removes the claim with it, and nobody is told.

**Tables:** `wishlist_items` (owner, name, link, position) and `wishlist_claims` (plan, wish, claimer). Server functions `claim_wish` and `unclaim_wish`, and `plan_wishlist` (a plan's wishes with each one's state for the reader: open, taken, yours).

**Motions:** Motion 10, Motion 20 · Claim an item.

**Not yet:** the chip-in's state on a wish ("The group's chip-in", `bday-3`); prices, notes or photos on a wish; affiliate links; sharing your list outside a plan; a push when someone claims.

**Done when**

1. Your profile shows Your wishlist as `V2BdayWishMine`, light and dark; adding, changing and removing a link works, and the eleventh is refused.
2. The access tests prove, as each test person, that the owner can't read any claim; that friends read only taken or not, and who only for their own; that only active members of the plan's group, during the plan, can read the list or claim; and that a claim can be undone only by its claimer.
3. From the plan, a friend sees `V2BdayWish`, claims with Motion 20, sees "You're getting this" with Undo, and another friend sees Taken with no name.
4. A wish claimed in one group reads open in another group's plan for the same person.
5. The owner's list looks the same whatever is claimed, before, on and after the day.
6. The plan's row counts as Builds 6 says.
7. The heads-up and Home card words are as Builds 7 says.
8. At the largest text size on a small phone nothing is cut off; the boards' goldens are in; `flutter analyze`, `scripts/check_all.py`, the database tests and GitHub CI pass.

## Decided

1. **Naming:** `bday-2`, plan `docs/sprints/bday-2-plan.md`, branches `bday-2/<topic>`, pull request "Birthday 2 · The wishlist".
2. **Separate from Secret Santa's wishes.** Santa's list stays per exchange; this one is per person. Nothing is copied between them. The tiles and the add sheet reuse Santa's (`lib/features/santa/screen/your_wish_list.dart`, `add_link_sheet.dart`) where they fit, moved to a shared place only if both need the same file.
3. **Limits reuse `app_config`:** `wish_links_max_count` (10), `wish_link_name_max_length` (60), `wish_link_url_max_length` (2000).
4. **Order:** the owner's order (newest at the end); no reordering in this piece.
5. **A friend can claim more than one wish.** Taken tiles stay in place, dimmed as the board draws them.
6. **After the day,** claims stay readable to friends on the plan for the 7 days, then close with it.
7. **No pushes and no bell rows** for the wishlist.
8. **Testing and goldens** as `bday-1`'s Decided 17 and 18.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| A | Server: the two tables, access rules, functions, tests, the Supabase repository, the seeds, the plan and the "Design:" commit | `bday-2/server` | this plan approved and `bday-1`'s groundwork pushed; the migration after `bday-1`'s server is merged into `dev` | 2, 4 |
| B | Screens: your wishlist, a friend's wishlist, the plan row, the words | `bday-2/screens` | A's first commit pushed (cut from it; it sits on `bday-1`'s groundwork until `bday-1` merges) | 1, 3, 5 to 7 |
| Join | Merges A and B, goldens, checks, one pull request "Birthday 2 · The wishlist" | `bday-2/wishlist` | A and B pushed, `bday-1`'s card merged into `dev` | 8, and 1 to 7 joined |
| Close | Checks, `/rls-audit`, review, phone steps, note and hand-off | `bday-2/close` | the pull request merged | all, on `dev` |

### Part A · Server

- **Owns:** one migration, its tests, `docs/names.json` rows, `lib/features/birthday/wishlist/data/` (the repository interface's Supabase side), the seeds (a test person with a list, some claimed), the spec rows; first commits the plan unchanged and the "Design:" index change.
- **Gives Part B:** `WishlistRepository` (`mine()`, `add`, `change`, `remove`, `forPlan(planId)`, `claim`, `unclaim`) with a fake, in its first commit (the plan, the index change, the names and the interface), which it pushes before writing the migration so B can start.

### Part B · Screens

- **Owns:** `lib/features/birthday/wishlist/` (but `data/`), its line in `plan_rows.dart`, the section in `lib/features/you/`, the words in Builds 7.
- **Leaves alone:** Santa's screens, unless Decided 2 moves a shared file, which it says in its part note.

### Join and Close

As `bday-1`'s. The join waits for `bday-1`'s card pull request so the plan page and your profile are there.
