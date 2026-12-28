# Rounds+ piece 1 · Part S · Apple's store

Built Dec 28, 2026 on `plus-1/store-kit`, from `docs/sprints/plus-plan.md` with amendment 2 (approved by Caleb, Dec 27, 2026), Part S. Cut from `dev` at `1f72f1a`, with Part G in it. Pull request into `dev`: "Plus 1 · Part S: Apple's store".

The close folds this note into the piece's own note.

**Nothing here has talked to Apple.** It is tested against a fake of Apple's side. The first real purchase is the close's, once the Paid Apps agreement is active and the 18 products exist.

## What was built

Builds 3's purchase and restore. No screen, and nothing a person sees until Part B's Buy screen is in.

- **`StoreKitPlusStore`** (`lib/features/plus/store/store_kit_plus_store.dart`): Apple's store through StoreKit 2.
  - **Prices** are Apple's own words, with the same price as a number for "Save 30%".
  - **Buying** hands Apple the token from `start_plus_purchase`, unchanged. It is over when Apple's sheet is gone. A closed sheet says `cancelled`, an error `failed`, a parent to ask `waiting`. When the person paid it says nothing, and `turnedOn` follows once the server has the purchase.
  - **Restore** asks Apple to bring the phone up to date, sends the server every Rounds+ the account has now, and says one thing.
  - **Manage** opens Apple's subscription sheet, or `https://apps.apple.com/account/subscriptions` if the sheet can't open.
- **`PurchaseHandOver`:** posts each purchase to `apple-notices` and tells Apple it is finished only once the server has it. With no answer it tries again after 2 seconds, then 4, and so on up to every 5 minutes while Rounds is open. A purchase that isn't finished comes back from Apple the next time Rounds opens.
- **`AppleNotices`** and `SupabaseAppleNotices`: the call to the server function, and what each answer means.
- **`plusStoreWatchProvider`** makes the store as the app opens, so a renewal, an approved Ask to Buy, a refund or a purchase left over from last time reaches the server with nobody on the Buy screen.
- **`plusStoreProvider`:** on iPhone, Apple's store. In a debug build the stand-in sells when Apple has neither product (`StandInWhenNoneStore`). A release build never reaches the stand-in. Android sells nothing.

Files outside the ones this part owns:

| File | The change |
| --- | --- |
| `scripts/selftest.py` | One line: the guard it breaks on purpose now reads `return ref.watch(phonePlusStoreProvider);`. `scripts/check_release_guards.py` is unchanged |
| `test/support/app_harness.dart`, `fake_plus_store.dart` | Tests of the whole app get an iPhone store with no products, so they still meet the stand-in |

## What was left out, and why

- **A StoreKit test file,** as the plan says: the server refuses what the Mac signs.
- **Every screen, the server, `lib/main.dart`,** as the plan says.

## The package, checked before coding

`in_app_purchase_storekit` 0.4.17+1 is the newest there is (Dec 16, 2026). Read in its source and changelog:

| What the plan leans on | What the package does |
| --- | --- |
| The account token | Passed to Apple as `appAccountToken` when it is a UUID, which the server's token is. One that isn't is dropped with no error |
| The server verification data is Apple's signed transaction | Yes, since 0.4.2: `jwsRepresentation` |
| The Manage sheet | `showManageSubscriptions`, since 0.4.14 |

Two more things it does that shaped this part: its own `restorePurchases` never asks Apple to sync, and it refuses a second purchase of a product while an unfinished one exists.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb. None changes what a screen looks like.

- **S1: `stale` and `noted` finish a purchase too, not only `recorded`.** The plan names `recorded` alone. `stale` is what the phone gets when Apple's own notice reached the server first, and `noted` when the buyer has left the group: in both, the server has the subscription. Left unfinished, each would come back at every opening, and Apple's package would refuse to sell that product to the person again. The function's README says neither needs sending again. `stale` also says `turnedOn`; `noted` doesn't.
- **S2: a purchase the server can't place is left unfinished.** `unknown_token`, `unknown_product`, `ignored` and a 400 write nothing on the server, so Apple isn't told it is done. It isn't sent over and over, only once each time Rounds opens.
- **S3: a paid purchase whose post fails never says `failed`.** That word shows "You weren't charged", and they were. It says nothing and keeps trying. The Buy screen has its own line for slow.
- **S4: restore says `failed` when Apple or the server can't be reached,** not `nothingToRestore`, which would tell someone who paid that they hadn't. Closing Apple's sign-in says `cancelled`.
- **S5: buying a product that has an unfinished purchase** sends that purchase again. If it is for this group, the person has paid and it goes on as after the sheet. If it is for another group, this try says `failed`: nothing was charged this time.
- **S6: the store hears Apple through the package's StoreKit 2 interface,** not its shared `purchaseStream`. The shared one hides how the sheet ended until after `buy` is over, and would need one more package in `pubspec.yaml`.
- **S7: in a debug build Manage is always Apple's,** with a test pass too.

## Names added or changed

None in `docs/names.json`: no table or server function.

## For the other parts

- **B:** `buy()` completes when Apple's sheet is gone, never waits for the server, and never throws. `cancelled`, `failed` and `waiting` are said before it completes. `restore()` completes once everything was posted, and says one of `turnedOn`, `nothingToRestore`, `failed` or `cancelled`. `turnedOn` can be about another of the person's groups, and can come after a `failed` restore, when a later try gets through.
- **B, C, D:** ask for the products before buying, as the Buy screen does. In a debug build that is when Apple's store or the stand-in is picked.
- **Tests:** `FakeStoreKit` answers the package's channels as the iPhone would, and `FakeAppleNotices` is the server.

## Known bugs and rough edges

- **The same Apple account used by two people in Rounds.** If the first already pays for that product, Apple says so instead of selling it. What the package then reports isn't known; it is in the close's steps.
- **A purchase made against the other server** (staging and live) stays unfinished until Rounds opens against its own. Until then Apple's package won't sell that product again to the same test account in the other build. Clearing the test account's purchase history in App Store Connect is the way round it.
- **A refund says `turnedOn`,** since the server took it like any purchase. Nothing turns on by it: a screen reads the group's pass.

## Done-when checks

| Line | Result | How |
| --- | --- | --- |
| A purchase, a renewal at launch, a restore, Ask to Buy, an error, a cancel | Passed | `store_kit_plus_store_test.dart`, on the package's real Dart side with a fake iPhone side |
| A post that fails and is sent again | Passed | The same: in one opening, and in the next |
| A purchase is never finished before the server recorded it | Passed | The same: with the server slow, out of reach, refusing, and not able to place it |
| A release build can't reach the stand-in | Passed | `check_release_guards.py`, and `selftest.py` breaking it four ways |
| Done when 1 to 3 (a sandbox purchase, restore on a second iPhone, lapse and renewal) | Not run | The close's |

## Phone steps

For this pull request, once Part B's Buy screen is in `dev`: in a debug build on an iPhone simulator, buy from the Buy screen and see the stand-in's two prices and the thank-you.

For the close, on a real iPhone with a sandbox account, a build against staging, the Paid Apps agreement active and the products made:

1. Open the Buy screen. The two prices are Apple's.
2. Tap Get, then close Apple's sheet. Nothing changes.
3. Buy monthly. Rounds+ is on within a few seconds, on a second member's phone too.
4. On a second iPhone with the same Apple account, delete and install Rounds, sign in, and tap Restore. Rounds+ is found.
5. Buy, and turn on Airplane Mode as Apple's sheet closes. Close Rounds, turn it off, open Rounds. The group has Rounds+.
6. Leave a sandbox month to renew with Rounds closed, then open it. The pass shows the new date. Turn renewal off in Manage and let it lapse.
7. With Ask to Buy on for the sandbox account: buy, see "waiting", approve it, and see it turn on with the Buy screen closed.
8. Tap Manage with Apple. Apple's sheet opens inside Rounds.
9. Ask for a refund of a sandbox purchase. Rounds+ goes off.
10. Sign in to Rounds as someone else on the same Apple account and try to buy. Write down what Apple and the Buy screen say.

## Checks

- `python3 scripts/check_all.py`: clean. `python3 scripts/selftest.py`: 178 of 178.
- `flutter analyze`: no issues.
- The store's own tests: 54 passed. The pass's tests beside them pass too.
- With `dev` as it was before pull request 197: the whole-app tests and `test/core`, 1,378 passed, 2 skipped, none failed.
- The rest of the Flutter tests, the board shots and the Android build are CI's on the pull request. No golden is touched.
- The plan names the branch `plus-1/apple-store`. Its first commit held a made-up token in a test that the secret scan reads as a key, so the work moved to `plus-1/store-kit` with that line changed. Nothing else differs, and no real key was in it.
- Not run: anything against Apple, and an iPhone build. No Swift is added; the package came in with Part G.
