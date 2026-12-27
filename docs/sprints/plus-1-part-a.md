# Rounds+ piece 1 · Part A · The pass on the server

Built Dec 25, 2026 on `plus-1/server`, from the approved `docs/sprints/plus-plan.md` (approved by Caleb on Dec 25, 2026), piece `plus-1`, Part A. Cut from `dev` at `fdd4fd2`. Pull request 165 into `dev`: "Rounds+ 1 · Part A: the pass on the server".

The close folds this note into `docs/sprints/plus-1.md`.

## What was built

Builds 1, 2, 7 and 8, and the server side of Done when 4, 5 and 7. No screen, and nothing under `lib/`.

- **The approved plans, unchanged**, as the first part's first commit: `docs/sprints/2.0-plan.md` and `docs/sprints/plus-plan.md`.
- **Migration** `supabase/migrations/20261225210000_rounds_plus_pass.sql` (its header lists everything):
  - **Builds 1.** `group_passes`: one row per Apple subscription and the group it was bought for, with who bought it, yearly or monthly, until when, Apple's grace days, whether it renews, and a refund. `group_has_plus(group_id)` is the one question every paid rule asks. `group_plus(group_id)` is the pass as a member sees it: `none`, `active`, `grace` or `lapsed`, who bought it, until when, whether it renews.
  - **Builds 2.** `record_plus_notice` writes what Apple signed to the pass. The service role only. `start_plus_purchase(group_id)` is what the phone calls before Apple's sheet: it refuses a group that has Rounds+ (Decided 4) and gives the id to hand Apple (`pass_tokens`) and the two products to offer.
  - **Builds 7.** Apple's grace days count as active; after them the group is lapsed; a renewal or a new purchase brings it back.
  - **Builds 8.** `set_test_plus(group_id, state)`: a member sets a test pass on their own group to `active`, `grace`, `lapsed` or `off`, with no purchase. Refused (RD096) unless `app_config`'s `plus_test_switch` is true. A migration never sets it: it is true on the local stack (the seeds) and on staging once Caleb runs one line there (`docs/RELEASES.md`, "Staging, before the first test").
- **Server function** `supabase/functions/apple-notices/` (its `README.md` is the contract): takes Apple's App Store Server Notifications (version 2) and the signed transaction a phone hands over after buying, proves Apple's signature back to Apple Root CA - G3, checks the purchase is this app's, and calls `record_plus_notice`. No secret of its own, no outside package.
- **Tests:** `supabase/tests/rounds_plus_pass_test.sql` (209 checks) and the function's own (69).
- **Seeds:** `supabase/seeds/cases.sql` turns the test switch on for the local stack; `cases_test.sql` checks it (40 checks, was 36).
- **Names and spec:** the two tables and seven functions in `docs/names.json`; the spec's rows for the two tables and the two `app_config` keys (Caleb's yes, Dec 25, 3:15 PM Central).

Every file this part touched outside its own new ones:

| File | Why |
| --- | --- |
| `docs/names.json` | The new tables and functions |
| `docs/spec/v1-feature-spec.md` | The two table rows, the two `app_config` keys, the "Updated Dec 25" line |
| `docs/RELEASES.md` | One row under "Staging, before the first test": the test switch |
| `supabase/config.toml` | `[functions.apple-notices]`, `verify_jwt = false` |
| `supabase/seeds/cases.sql`, `supabase/seeds/cases_test.sql` | The test switch on, locally, and its checks |
| `supabase/tests/crew_access_test.sql` | Its list of every security definer function gains this part's five |
| `supabase/tests/crew_finish_access_test.sql`, `supabase/tests/events_finish_access_test.sql` | Their list of every table sent live gains `group_passes` |

## What was left out, and why

- **Everything on the phone:** the Buy screen, buying and restoring, the pass rows, the locked state (Parts B and C).
- **No paid rule yet.** Nothing in the app is locked by this part. Each later piece calls `group_has_plus` where its feature starts.
- **What Apple charged isn't stored.** `plus-3` splits "the amount Apple charged"; the price and currency are in Apple's transaction and `plus-3` A can add them to `record_plus_notice` when it knows the shape it needs.
- **Google Play.** Buying is on iPhone first (Builds 6); an Android member of a paid group is covered because the pass is the group's.
- **A real purchase.** Nothing can be test-bought until the Paid Apps agreement is done. The tests sign with a chain made in Apple's shape, and the chain check is also proven against real certificates of Apple's.

## Schema changes

`supabase/migrations/20261225210000_rounds_plus_pass.sql`: tables `group_passes` and `pass_tokens`; functions `group_has_plus`, `group_plus`, `start_plus_purchase`, `record_plus_notice`, `set_test_plus`, `plus_product_id`, `pass_is_on`; `app_config` keys `plus_slots` (3; raised to 9 on Dec 27 by `20261227190000_plus_nine_groups.sql`) and `plus_test_switch` (false); `group_passes` joins the live publication. New errors: RD094 `plus_already_on`, RD095 `plus_no_slot`, RD096 `plus_test_off`. The next free code is RD097.

## Decisions made along the way

- **A1** (the coordinator's call, Dec 25, for Caleb to change): **one person can hold a pass for up to 3 groups at once.** Apple allows one live subscription per subscription group, so Decided 1's "a person in three groups buys three" needs a subscription group per pass. The number is `plus_slots` in `app_config`; raising it means making the next subscription group and its two products in App Store Connect first. **Six products to create:** `com.calebbyers.rounds.plus.<n>.yearly` and `.monthly` for n = 1, 2, 3, each n its own subscription group (`supabase/functions/apple-notices/README.md` has the table). A fourth purchase answers RD095. **Changed by Caleb on Dec 27, 2026:** no limit on how many groups one person can buy for, with nine as the real ceiling, so `plus_slots` is 9 and there are 18 products to create, n = 1 to 9 (`docs/sprints/plus-1-nine-groups.md`). A tenth purchase at once answers RD095.
- **A2** (default, waiting on Caleb): **the phone also hands the server its signed transaction** right after buying, to the same function. Apple's notice can take a while, and Done when 1 wants "within a few seconds". It is Apple's signature that is trusted, not the phone.
- **A3** (default): **sandbox purchases count, on live too.** App Review and TestFlight buy in Apple's sandbox against the live server, so it can't be refused there. A TestFlight tester's free sandbox purchase therefore gives their group Rounds+ on live. Sandbox and production passes are kept apart (`environment`).
- **A4** (default): **the buyer leaving (Decided 3).** The pass runs to the end of the period already paid. Renewals Apple charges after that are noted but don't extend it. The first period of a purchase always counts. If the buyer rejoins, the next renewal counts again. A buyer who deletes their account is the same: the pass stays to the end of the period with no buyer named.
- **A5** (default): **Apple's grace days count only while the buyer is still in the group.** They stop counting the moment the buyer leaves or deletes their account, since nothing was paid for them, and count again if the buyer comes back inside them.
- **A6** (default): **a refund of the period the group has ends the pass at once,** also when a later renewal was noted after the buyer left. Apple undoing a refund brings it back.
- **A7** (default): **one subscription covers one group at a time.** Bought again later for another group, it ends for the first, and nothing sent again from before the move brings the first back. (This takes two Rounds accounts on one Apple ID; one account is always given a free slot instead.)
- **A8** (default): **an old notice never undoes a newer one.** A notice is taken only when its period ends later than the one held, or it is the same period signed later. Apple's notification type decides nothing.
- **A9** (default): **`group_has_plus` answers anyone signed in, for any group id.** Whether a group has Rounds+ isn't private, and row-level security rules have to call it. Who bought it and until when are for members only.
- **A10** (default): **the test switch is a member's own group only, and only where the database says so.** A test pass is a row of its own (`environment` = `test`), never touches one Apple wrote, and counts only while the switch is on.
- **A11** (default): **certificates are checked as Apple's own library does without its online option:** the chain, Apple's markers, the dates at the time of signing. Not whether Apple has since revoked a certificate.
- **A12** (default): **Family Sharing passes are ignored**, and should stay off on every product (18 since Dec 27).
- **A13:** the two plans were committed under the names the coordinator gave, `2.0-plan.md` and `plus-plan.md`. The hook that guards a committed plan and `/sprint`'s `<id>-plan.md` look for `plus-1-plan.md`, so neither finds these. Left as asked; one for the coordinator.
- **A14:** Apple's root certificate was taken from a public copy and matched to Apple's published SHA-256 fingerprint (`63:34:3A:BF:…:3E:91:79`, in `apple_root.ts` and checked by a test), because this session can't reach apple.com. Worth one look against https://www.apple.com/certificateauthority/ before live.

## Names added or changed

Tables `group_passes`, `pass_tokens`. Server functions `group_has_plus`, `group_plus`, `start_plus_purchase`, `record_plus_notice`, `set_test_plus`, `plus_product_id`, `pass_is_on`. All in `docs/names.json`. The Edge Function is `apple-notices`.

## For the other parts

- **Every paid rule** (photos, limits, themes, search and the rest): call `public.group_has_plus(group_id)`, in a policy or a function. Nothing else decides. To try one without a purchase, `select public.set_test_plus('<group id>', 'active')` as a member, locally or on staging.
- **Buying (B):**
  1. `start_plus_purchase(group_id)` gives `{token, slot, yearly, monthly}`. RD094 means the group already has it (Decided 4): show that. RD095 means the person holds three already.
  2. Buy `yearly` or `monthly` with the token as the purchase's `applicationUserName` (StoreKit's `appAccountToken`; it must be that uuid, unchanged). `in_app_purchase_storekit` 0.4.1 or later, StoreKit 2.
  3. Post `{"signedTransaction": <serverVerificationData>}` to `/functions/v1/apple-notices`. `{"status": "recorded"}` means the group has Rounds+. Post it again for every transaction StoreKit hands the app later (renewals, restore): it is safe to repeat.
  4. Restore is the same post: the token is inside Apple's transaction, so the server already knows the group.
- **The pass rows and the locked state (C):** read `group_plus(group_id)`: `{state, plan, buyer_id, buyer_name, is_buyer, buyer_in_group, until, renews, test}`. Listen to `group_passes` live for the group to know when to read again; a lapse by time sends no change, so read again when the screen opens too. A debug-only row can call `set_test_plus`.
- **Wording C needs a board for:** when a buyer leaves the group, deletes their account, or the group is deleted, Apple keeps charging until they turn renewal off. They should be told, with Manage (Apple asks for this with account deletion).
- **`plus-2` A:** "Rounds+ is on Sam" is `buyer_name`, kept while the buyer is still a profile.
- **`plus-3` A:** see "What was left out": the amount.
- **The search part (its migration is `20261225214500_search.sql`)** also adds to `crew_access_test.sql`'s list and to `app_config`'s comment. Keep both.

## Known bugs and rough edges

- **Two members buying for one group in the same minute.** `start_plus_purchase` refuses the second only once the first is recorded. Both can reach Apple's sheet; both would be charged and the group would have two passes. The second buyer would need a refund from Apple. Rare, and the phone's hand-over (A2) makes the gap seconds.
- **A deleted group's subscription keeps its slot** until it ends, since Apple still holds it. The buyer has to turn renewal off.
- **A refund undone after the buyer left and Apple renewed** doesn't bring the old period back: the group stays lapsed until someone buys. Rare, and the safe side.
- **Yearly and monthly must not be ranked monthly above yearly** in App Store Connect (the README says how): a switch to a shorter period that takes effect at once would be read as an old notice.
- **A lapse sends no live change:** nothing is written when time passes. Screens read `group_plus` when they open.
- **Not runnable here:** `supabase db lint` and the security advisors. CI runs both.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| 1. A sandbox purchase turns Rounds+ on within seconds | Not run | Needs the Paid Apps agreement and Part B. The server side is tested: a signed purchase, by notice or from the phone, is recorded and `group_has_plus` is true |
| 2. Restore on a second iPhone | Not run | Part B. The server needs nothing more: the same post |
| 3. A sandbox lapse and renewal | Server side passed | `rounds_plus_pass_test.sql`: grace, lapse, recovery, renewal, the buyer leaving in the grace days. On a phone: the close |
| 4. A person in two groups who buys for one sees only that one unlocked | Passed | `rounds_plus_pass_test.sql` |
| 5. Nobody can turn Rounds+ on from the phone alone | Passed | `rounds_plus_pass_test.sql` (no write to either table, `record_plus_notice` and the switch key closed to the phone, signed out too); the function's tests (nothing unsigned, signed by someone else, changed after signing or for another app is recorded); and the access audit below |
| 6. Screens match their boards | Not this part | |
| 7. The buyer leaving or deleting their account | Passed | `rounds_plus_pass_test.sql` |

## Phone steps

None for this part. For the close, once the agreement is done and the products exist (18 since Dec 27): buy in the sandbox as one member and watch a second member's phone; let it lapse (a sandbox month is 5 minutes); renew; restore on a second iPhone.

The staging switch has no screen yet: Part C adds a debug row for it. Until then it is tried through the database tests.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, 2,201 Dart files, release guards, push words, 220 boards, 9 tour stops).
- Database tests, on a scratch Postgres 16 with pgTAP built from every migration (no Docker in this session): 0 of 107 files failed. `rounds_plus_pass_test.sql`: 209 of 209. `supabase/seeds/cases_test.sql`: 40 of 40.
- `deno test` in `supabase/functions/apple-notices`: 69 passed, type-checked; `deno lint` clean.
- gitleaks over the branch: no leaks.
- `flutter analyze` and the Flutter tests: not run here, no Dart file changed. CI runs them.
- `supabase db lint` and the security advisors: not runnable here. CI runs them.
- **Access audit** (`rls-auditor`, Dec 25), on a copy of the built database, as Sam, another group's member and signed out: no way found to turn a pass on without a purchase Apple signed. Row-level security, grants, the definer functions' search paths, Apple's ids hidden from the phone and the switch all passed. It found four things, all fixed in this branch with tests: one subscription could be made to cover two groups by sending an old transaction again (A7); grace days kept counting after the buyer left (A5); a refund could be missed after a noted renewal (A6); a test pass kept counting with the switch turned off (A10). Not tested by it: Realtime hiding Apple's ids (it applies the column grants; no Realtime server here), and anything needing Apple or a hosted project.
