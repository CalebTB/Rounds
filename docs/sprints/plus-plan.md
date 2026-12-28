# Rounds+ · the pass and its extras · the plan

**Approved by Caleb on Dec 25, 2026** ("approved of all plans", project chat, 2:48 PM Central), with the Decided lists as written. Part of `2.0-plan.md`. Written by the coordinator on Dec 25, 2026. The pass's prices and rules come from the Notion page "Rounds+ subscription deep dive" (https://app.notion.com/p/438f662d69e381fea6d5c30461eb6526).

**Amended Dec 27, 2026** (approved by Caleb, 4:27 PM Central): a free group never sees Rounds+ outside the Buy screen. See `hidden-plan.md`.

**Amendment 2, approved by Caleb on Dec 27, 2026** (card "Approve it" in the thread "Ready the Buy screen build plan", 4:54 PM Central). Written Dec 27, 2026, against `dev` at `0ff411a`, after he approved all three sets of Rounds+ boards at 4:34 PM Central. It makes `plus-1` Parts B and C, `plus-2` Part A and `plus-3` Part B ready to hand out: the parts cut smaller, each with its branch, what it starts after, its files, its boards and motions, its server calls and how to tell it is done.

**Depends on:** Apple's Paid Apps agreement (Caleb) before any test purchase. Everything below can be built without it; see "What waits on Apple".

## What amendment 2 changes

1. **Nothing about what Rounds+ is.** The pieces, their Builds, Done when and Decided 1 to 10 are as approved. Only the Parts table and what is under it are new.
2. **`plus-1` B and C become five parts** that run side by side after one short groundwork part: G (groundwork), B (the Buy screen and the thank-you), C (the pass in Group settings), D (leaving while you pay) and S (Apple's store). The Join merges B and C. D and S are small pull requests of their own.
3. **`plus-2` A becomes two parts:** A1, the voice on the server, and A2, the row, the picker and the bell. The nudge voices have no server side yet, and the words of a push are made on the server.
4. **`plus-3` B becomes three parts:** N, telling people on the server, M, Money showing the cost, and B, the offer, the split screen and the renewal ask.
5. **The split no longer waits for all of `plus-1`.** The groundwork leaves four empty spots that `plus-3` B fills, so it builds beside `plus-1` B and C.
6. **A stand-in for Apple's store** in debug builds, so every screen can be walked and tested before Apple's side exists.
7. **Decided 11 to 38:** my defaults, for Caleb to change.

## Up front: what this meets in `dev` and in other threads

Checked Dec 27, 4:50 PM Central, against `dev` at `0ff411a` and the branches and pull requests on GitHub.

| Other work | Where it stands | What it means here |
| --- | --- | --- |
| `hidden-1` (`hidden-1/free-groups`) | **Pull request 194, open, waits on Caleb** | **Every screen part below starts after it is in `dev`.** It adds the test that lists every sentence saying Rounds+ or Renew and the one file that may show it (`test/l10n/rounds_plus_words_test.dart`), and each part here adds its words to that list. It also adds the test that opens a free group's screens and finds no word about Rounds+ (`test/features/rounds_plus/free_group_sees_nothing_test.dart`). `plus-1` C also changes that test: a free group's Group settings may now show the one word Rounds+. G does not wait for it |
| `themes-1` C (`themes-1/picker`) | Building, nothing pushed yet | It owns `manage_owner_body.dart` and `manage_member_body.dart`. `plus-1` C and `plus-2` A2 each add one line to them, far from its lines. It also adds pages under Group settings in `app_tabs.dart`, as G does: the second to merge keeps both. The thank-you's "Pick a theme" and the pass page's Theme line can't open the picker until it is in `dev` (Decided 19) |
| Pull request 193 (`limits-1/close`) | Merged Dec 27, 4:37 PM CT | Nothing left to meet |
| `photos-2` (`photos-2/more`, parts A, B, C) | Building | C owns `lib/features/home/`. G adds two lines to `home_plans.dart` for the renewal card. Nothing else in common but the strings file, `app_icons.dart` and `design/INDEX.md`, where everyone adds at the end |
| `search-1` B and C (`search-1/open-result`) | **Pull request 195, open, waits on Caleb** | It changes `app_router.dart`, `app_routes.dart` and `app_tabs.dart`, as G does. The second to merge keeps both. The Buy screen's Search line uses its icon (see Part G) |
| `plus-2` B (app icons) | Merged (169, 173) | The thank-you and the pass page open its picker |
| The server: pull requests 165, 174, 176, 177 | Merged | Everything the phone calls is in `dev` and on staging. `group_plus`, `start_plus_purchase`, `set_test_plus`, `apple-notices`, `pass_cost`, `pass_split_asks`, `split_pass_cost`, `unsplit_pass_cost`, `close_pass_split_ask` |

Nothing here builds on unmerged work. Three parts can start now: `plus-1` G, `plus-2` A1 and `plus-3` N.

## Piece `plus-1` · The pass

**Goal:** one person buys Rounds+ for a group, and the server knows that group has it. Every paid feature asks the server one question: does this group have Rounds+?

**Needs first:** Part A (merged, pull request 165). For the screen parts, G and `hidden-1` in `dev`.

**Screens:** 29, each with a dark twin, on the canvas "Rounds · Rounds+" (https://claude.ai/artifact/1jMmM4G8gbhyNBnSXxDF8e), approved by Caleb on Dec 27, 2026, 4:34 PM Central. G copies them into `design/`. Each part's list is under its heading.

**Builds**

1. **The server's record:** which group has Rounds+, who bought it, until when, and whether it is active, in its grace days or lapsed. One function, `group_has_plus`, that every paid rule in the database uses.
2. **Apple tells the server.** A server function receives Apple's purchase and renewal notices and updates the record. The phone never decides on its own that a group has Rounds+.
3. **Buying on iPhone:** the Buy screen with yearly and monthly, Apple's sheet, then the thank-you moment. Restore purchases in the same place.
4. **The pass in Group settings:** what the group has, who bought it, when it renews, and Manage, which opens Apple's subscription page. Without Rounds+ it is one plain row, only the word Rounds+, for every member.
5. **No locked state.** What a free group can't use isn't shown. Any member can open the Buy screen from the Rounds+ row and buy. The Buy screen lists everything Rounds+ gives, address search included, since nothing else in the app does.
6. **Android and older versions:** an Android member of a paid group gets everything and sees "Rounds+ is on" with no Buy button. On Android the free group's row opens the same screen with "Buy on an iPhone for now" and no price.
7. **Lapse:** Apple's grace days count as active. After that the group is lapsed, and each feature follows its own lapse rule. Renewing brings everything back.
8. **A test switch for staging,** so every other piece can be built and tested without a real purchase.

**Tables:** none new. `group_passes` and `pass_tokens` exist.

**Motions:** 66 `MotionPlusBuy` (opening Rounds+), 67 `MotionPlusThanks` (buying it, to thank you), 68 `MotionPlusOn` (Rounds+ turns on).

**Tour:** no change. No stop is ever about Rounds+ (`hidden-plan.md`, Decided 8), and no control a stop points at moves.

**Not yet:** buying on Android. A trial or promo codes. The price on the pass page (the server keeps the plan, not the amount). A What's new card. The Theme row, which is `themes-1` C's.

**Done when**

1. A sandbox purchase on a real iPhone turns Rounds+ on for that group within a few seconds, for every member on both phones.
2. Restore works on a second iPhone with the same Apple account.
3. A sandbox lapse turns it off after the grace days, and a renewal turns it back on.
4. A person in two groups who buys for one sees only that one unlocked.
5. Nobody can turn Rounds+ on for a group from the phone alone (RLS audit).
6. The Buy screen and the pass rows match their boards, light and dark.
7. The buyer leaving the group, or deleting their account, follows the Decided rules below.
8. A free group sees Rounds+ in one place only, the row in Group settings.
9. *(amendment 2)* In a debug build, on the local stack and on staging, the whole way from the Rounds+ row to the thank-you and back can be walked with the stand-in store, with no Apple account.

## Piece `plus-2` · The small extras

**Screens:** the app icon picker (built, pull requests 169 and 173). Nudge voices: 8 boards, each with a dark twin, approved Dec 27, 2026, 4:34 PM Central, with the Playful and Dry words as written on `V2NudgeVoiceWords`.

**Builds**

1. **"Rounds+ is on Sam"** in Group settings and on the thank-you moment. *(Amendment 2: the boards draw it inside `plus-1`'s screens, so `plus-1` B and C build it. Decided 11.)*
2. **Nudge voices:** the owner picks how the app's nudges are worded for the group, from three voices (today's, playful, dry).
3. **App icons:** members of a Rounds+ group can pick from five icons, on iPhone: Coral, Mono, Party, Daylight and Midnight (Caleb, Dec 25, 8:22 PM; the theme-matched icons come in a later release). Android keeps its icon in 2.0.

**Tables:** `group_nudge_voices`, new (Part A1). **Motions:** 69 `MotionNudgeVoice`. **Tour:** no change. **Not yet:** a voice for reminders, chat messages or birthdays; a voice for one-offs.

**Done when:** each matches its board; a free group doesn't see them; a lapse returns nudges to today's voice and the icon to the standard one.

## Piece `plus-3` · Split the cost of the pass

Caleb, Dec 25: in 2.0. He first said yes to it on Dec 16.

**Goal:** the person who bought Rounds+ can share what it cost with the group, the way a cost on an event is shared. Paying back is between friends: it never unlocks anything, and the group has Rounds+ whether or not anyone pays.

**Screens:** 18 boards, each with a dark twin, approved Dec 27, 2026, 4:34 PM Central.

**Builds**

1. **A cost that belongs to the group, not to an event.** Costs today sit on an event, so this is a new kind, and the Money tab, balances, Settle up and Nudge learn to show it.
2. **Split it:** after buying, or later from the pass in Group settings, the buyer picks who shares it. Even shares by default, the buyer included, and the shares can be changed.
3. **It shows as "Rounds+ for {group}"** in Money and in each person's balance with the buyer, and is paid back and marked paid like any share.
4. **Renewals:** when the pass renews, the buyer is asked once whether to split the new charge. Nothing is split without the buyer saying so.
5. **Only the buyer can split it,** and only for the amount Apple charged.

**Tables:** none new. Part N adds to `pass_charges` or `group_passes` what "don't ask again" needs. **Motions:** 70 `MotionPlusSplit`, 71 `MotionPlusShare`. **Tour:** no change. **Not yet:** sales tax in the amount; adding someone who joins later.

**Done when:** a buyer splits a yearly pass among four people and each sees their share in Money and in their balance; marking a share paid settles it as an event cost does; a member who never pays loses nothing; delete group's "Settle up first" rule counts these shares too; a renewal asks the buyer once; screens match their boards.

## Decided

1. One pass covers one group. A person in three groups who wants it for all buys three. (Deep dive.) There is no limit anyone is told about on how many groups one person can buy for (Caleb, Dec 27). The real ceiling is nine at once, since Apple needs a subscription group and two products for each pass one person holds: 18 products in App Store Connect ("9 should be fine", Caleb, Dec 27). It was three, the coordinator's default of Dec 25. Pull request 176.
2. Any member can buy, not only the owner.
3. If the buyer leaves the group, the pass stays until the period they paid for ends, then lapses unless someone else buys.
4. Two members can't both buy for the same group: the Buy screen says the group already has it.
5. Buying is Apple's in-app purchase, built directly with Flutter's in-app purchase package, with no outside billing service. Changeable if the `plus-1` Part A thread finds a strong reason.
6. No free trial and no promo codes in 2.0.
7. Three nudge voices and five app icons (Caleb's pick of five, Dec 25, 8:22 PM). The words and the icons are approved on their boards.
8. Splitting the pass: even shares by default, only the buyer can split, paying back never unlocks anything, and money is still settled outside Rounds as today.
9. A member who joins after the split isn't added to it. The buyer can split again at the next renewal.
10. If 2.0 runs long, `plus-3` leaves after search and before the bigger limits.

**Added by amendment 2.** Settled with the boards Caleb approved on Dec 27, where they were written beside the screens as defaults he could change: yearly is picked when the Buy screen opens; the thank-you reads "This round's on you" with everyone's faces; everyone sees who pays and when it renews, and only the buyer sees the plan; nobody gets a push when someone buys; only the buyer sees that Apple couldn't take a payment; leaving, deleting the group or deleting your account while you pay warns "Apple keeps charging you" and doesn't block; after ten seconds of turning on, the Buy screen says so and lets you close; the voice saves on a tap, is the owner's to pick, and goes back to Standard when Rounds+ ends; the split's amount can't be typed, everyone starts in, shares are even and leftover cents go to the buyer; the page underneath waits for the screen on top to close before it changes (his pick on Motion 70).

My defaults, approved with this amendment. Any can change:

11. **"Rounds+ is on Sam" is built with `plus-1`,** where the boards draw it. `plus-2` A is the nudge voices alone, and its branch is `plus-2/nudge-voices` in place of `plus-2/credit-voices`.
12. **The iPhone half of Flutter's in-app purchase package only** (`in_app_purchase_storekit`). The whole package would also put Google's billing code and its permission into the Android app, which sells nothing in 2.0. Part S can change this if it finds a strong reason.
13. **A stand-in for Apple's store** in debug builds: it shows the two prices and "buys" with the server's test switch. A release build can't reach it, checked the same way as "Sign in as".
14. **The Buy screen asks the server first** (`start_plus_purchase`), then asks Apple for that group's two products. The prices on screen are Apple's own words for them. "Save 30%" is worked out from Apple's two prices, rounded down, and isn't shown if yearly saves nothing.
15. **If Apple gives no products** (no connection, or before the products exist), the Buy screen keeps its list and shows the grey line "Couldn't reach the App Store." with Try again as the button. No board draws this; it uses the look of `V2PlusRestoreNone`'s line.
16. **"Manage with Apple" opens Apple's own subscription sheet** inside Rounds, and falls back to Apple's subscriptions link if the sheet can't open.
17. **The pass page:** "Since Jan 9, 2027" is the day the pass was first bought. A member doesn't see a Renews row during Apple's grace days. If the buyer's account is gone the card reads "Rounds+ is on" with the Rounds mark and no name.
18. **The row in Group settings with renewal off** reads "On you · ends Jan 9, 2028", following the pass page.
19. **A "good first thing" shows only when it leads somewhere:** the photos row needs a past event; "Pick a theme" is for the owner and appears once `themes-1` is in `dev`; "Pick your app icon" is iPhone only. The same for the pass page's Album, Theme and App icon lines.
20. **"Apple keeps charging you" shows only to the person who pays, for a pass that still renews.** A test pass shows it too, so the three sheets can be walked without Apple; test passes exist only where the test switch is on, never on live. Paying for several groups, deleting your account says "You pay for The Usuals and 2 more."
21. **A buyer the owner removes isn't warned.** No board draws it and they lose the group at once. Apple still emails them a receipt at each renewal. Flagged under "Found along the way".
22. **Group settings waits for the Buy screen to close** before the row says On and the new rows open (Motion 68), through one shared answer the rows read (`groupShowsPlusProvider`, Part G).
23. **The owner's pick of voice is kept when Rounds+ ends** and comes back with it. Meanwhile nudges are Standard and the row is gone. The same rule as themes.
24. **A nudge keeps the voice it was sent in.** The voice is written onto the nudge when it is made, so the push and the bell always agree.
25. **One nudge isn't on the words board:** two things to bring ("Ice and Chips still need someone. Can you bring one?"). It follows its neighbours: Playful "Ice and Chips are looking for a ride. Can you bring one?", Dry "Ice and Chips: still nobody. Can you bring one?"
26. **In the bell, a Playful or Dry nudge** shows the event's name and then the same sentence as its push: "Game night · Sam is saving you a spot. Are you in?" A Standard nudge reads exactly as today.
27. **A friend on the app in the store today (1.6)** gets the voiced push, since the server words it, and their bell shows Standard.
28. **The picker's three sample nudges** are an answer, a share and something to bring for "Game night", with the owner's own first name.
29. **Only phones on 2.0 are sent the split's push,** because only they can open the share. A new setting on the server holds that version.
30. **The first purchase is offered on the thank-you and on the pass page only.** The card on Home is for renewals, on that group's Home.
31. **A renewal whose last charge wasn't split** asks "Split the cost?" with "Apple charged you $24.99."
32. **Changing or undoing a split** is in the opened cost's menu, for the buyer, while nobody else has paid. No board draws the menu; it uses an event cost's.
33. **"Split it" on a renewal opens with the same people as last time,** as the boards' note says. Part N makes the server remember them.
34. **"Marked as paid" for a pass share** keeps today's words for several costs: "Riley marked the $3.57 they owed you as paid."
35. **The split's push follows the Balance reminders switch** in Settings.
36. **Error codes:** the new server parts use the ones that exist (RD021 `not_owner`, RD105 `plus_only`). If one needs a new code, A1 takes from RD120 up and N from RD125 up, so neither meets `themes-1` C's.
37. **S and D open their own small pull requests.** The Join is B and C, as approved.
38. **`V2PlusDroidBuy` is built by B,** not C: it is the Buy screen with nothing to buy.

## What waits on Apple

**Can be built now:** all of it.

**Can be tested now, with no Apple account:** every screen and motion, in tests, goldens and by hand, with the stand-in store on the local stack. On staging the same, once Caleb turns the test switch on there (one line, `docs/RELEASES.md`, "Staging, before the first test"). The server side is already tested (pull requests 165, 174, 176, 177).

**Can't be tested until the Paid Apps agreement is active and the products exist:**

- Apple's real payment sheet, and a real purchase turning Rounds+ on (Done when 1).
- Restore on a second iPhone (Done when 2), a lapse and a renewal (Done when 3).
- "Waiting for a yes" (Ask to Buy), "Apple couldn't take the payment" (grace days) and a refund.
- That Apple's price reaches the server, so the split has an amount (`pass_cost` should say 2499 or 299).
- Part S's code against Apple at all. Until then it is tested against a fake of Apple's side, and is the one part nobody has seen run.

These are the `plus-1` close's phone steps. A StoreKit test file on the Mac is no shortcut: the server only trusts purchases Apple signed, so a purchase made on the Mac never turns Rounds+ on.

## What needs Caleb

1. **The Paid Apps agreement,** with banking and tax. Nothing can be test-bought before it is active.
2. **The 18 products** in App Store Connect: `com.calebbyers.rounds.plus.<1 to 9>.yearly` and `.monthly`, each number its own subscription group, yearly and monthly at the same level, $24.99 and $2.99, Family Sharing off, Billing Grace Period on. The steps are in `supabase/functions/apple-notices/README.md`. The two for number 1 are enough for a first test; App Review needs all 18.
3. **Apple's server notices pointed at `apple-notices`,** and a sandbox Apple account on his iPhone (same README).
4. **The test switch on staging,** one line, to walk the screens there before Apple's side is ready.
5. **Still open from Part A:** a TestFlight tester's free sandbox purchase gives their group Rounds+ on live; and comparing Apple's root fingerprint with apple.com.
6. **Still open from the boards:** Android's "Buy on an iPhone for now". Google allows it for US users; other countries are unconfirmed. The safe version drops the line.
7. **Approving amendment 2 also said yes to:**
   - copying the 55 Rounds+ boards, their dark twins and Motions 66 to 71 into `design/`;
   - the package `in_app_purchase_storekit`;
   - three additions to `docs/spec/v1-feature-spec.md`: the table `group_nudge_voices`, the notification kind for a split, and the setting that holds the version for the split's push.

## Found along the way

- **A buyer the owner removes** keeps paying Apple and is told nothing by Rounds (Decided 21). A line in the owner's "Remove Sam?" sheet, such as "Sam pays for Rounds+. It runs until Jan 9.", would at least tell the owner. Not drawn, not built.
- **Two members buying in the same minute** can both be charged (Part A's note). The second needs a refund from Apple. Rare; the Buy screen shows `V2PlusTaken` as soon as the first is recorded.
- **Apple's sheet on the board** (`V2PlusBuyApple`) is a picture of Apple's own. It isn't built and gets no golden.
- **Three boards are pictures of a lock screen or a word list** (`V2NudgeVoicePushPlayful`, `V2NudgeVoicePushDry`, `V2NudgeVoiceWords`, and `V2PlusSplitPush`): they are the server's words. They get no golden; the push words test holds them.

## Parts

| Part | What it builds | Branch | Starts after | Done when lines |
| --- | --- | --- | --- | --- |
| `plus-1` A | The server's record, `group_has_plus`, Apple's notices, the staging switch | `plus-1/server` | **Merged**, pull request 165 | 4, 5, 7 on the server |
| `plus-1` G | Groundwork: the boards into `design/`, the package, the pass as the phone reads it, the store's interface and stand-in, the pages and their addresses, four empty spots for the split. Own small pull request | `plus-1/groundwork` | nothing; can start now | 9, in part |
| `plus-1` B | The Buy screen, the thank-you, restore, Android's Buy screen | `plus-1/buy` | G and `hidden-1` in `dev` | 6, 8, 9 |
| `plus-1` C | The pass in Group settings: the row, the pass page, the yellow line, Android's version, the debug switch | `plus-1/pass-rows` | G and `hidden-1` in `dev` | 4, 6, 8 |
| `plus-1` D | Leaving, deleting the group or your account while you pay. Own small pull request | `plus-1/leaving` | G and `hidden-1` in `dev` | 7 |
| `plus-1` S | Apple's store: the real purchase, restore and Manage. Own small pull request | `plus-1/apple-store` | G in `dev` | 1 to 3, as far as tests go |
| `plus-1` Join | Merges B and C, wires what needs both, board shots, one pull request "Rounds+ 1 · The pass" | `plus-1/pass` | B and C pushed | 6, 8, 9 on everything together |
| `plus-1` Close | Full checks, RLS audit, review, phone steps with a sandbox purchase | `plus-1/close` | Join, D and S merged. Its phone steps wait for the Paid Apps agreement and the products | all |
| `plus-2` A1 | The nudge voice on the server and in the push's words. Own pull request | `plus-2/voice-server` | nothing; can start now | the lapse line, on the server |
| `plus-2` A2 | The Nudge voice row, the picker, the bell. Pull request "Rounds+ 2 · Nudge voices" | `plus-2/nudge-voices` | A1, G and `hidden-1` in `dev` | all |
| `plus-2` B | App icons | `plus-2/app-icons` | **Merged**, pull requests 169 and 173 | |
| `plus-2` Close | Full checks, RLS audit of A1, review, phone steps | `plus-2/close` | A2 merged | all |
| `plus-3` A | The group cost on the server | `plus-3/group-cost` | **Merged**, pull request 174 | |
| `plus-3` N | Telling people about a split, and renewals that stop asking. Own small pull request | `plus-3/split-notice` | nothing; can start now | "a renewal asks once", on the server |
| `plus-3` M | Money, the opened cost, Settle up and the bell showing the pass's cost. Own pull request | `plus-3/money` | N, G and `hidden-1` in `dev` | shares in Money and balances, marked paid |
| `plus-3` B | The offer to split, the split screen, the renewal card. Own pull request | `plus-3/split` | N, G and `hidden-1` in `dev` | splitting among four, the renewal ask |
| `plus-3` Close | Full checks, RLS audit, review, phone steps | `plus-3/close` | M, B and `plus-1` Join merged | all |

**Side by side:** G, A1 and N start together. Then B, C, D, S, A2, M and `plus-3` B all run at once.

**Rules every part follows**

- Stay inside "Owns". A change to another part's file is only what "Touches" lists.
- Words go at the end of `lib/l10n/app_en.arb` in one block under the part's prefix. Every sentence that says Rounds+ or Renew is added to the list in `test/l10n/rounds_plus_words_test.dart` with the one file that shows it. That test fails if a listed sentence is used in a second file, so a sentence two screens share is drawn by one shared widget. The second pull request to merge keeps both blocks and makes the generated files again.
- Sizes and timings a part needs go in one new amounts file in `lib/core/theme/`, named for the part, with one line added to `theme.dart`.
- `docs/built-boards.json` and the goldens belong to whoever the part says makes the board shots.
- A widget never calls Supabase or Apple. It reads a provider; the provider calls the repository or the store.
- The pull request says what to check on the phone, lists its own defaults under "Decided", and is not merged by the thread.

### `plus-1` Part G · Groundwork

Small and first. Everything two or more parts would otherwise both write.

- **Builds:** nothing a person sees. Done when 9 starts here.
- **Does, in this order:**
  1. **The plan.** Commits this file as `docs/sprints/plus-plan.md`, unchanged, in place of the older copy. (`hidden-1` replaces the same file with the Dec 27 copy. Whichever merges second keeps this one, the newer.)
  2. **The boards.** Copies the 55 boards, their dark twins and Motions 66 to 71 from the live canvas (slug `05ea08f3-b665-4517-9841-c529ce0fcb83`, folder `project/`) into `design/screens/light`, `design/screens/dark` and `design/motion`, by script, and lists them in `design/INDEX.md` and `design/index.json` under "Rounds+". From the live canvas, never from `/mnt/project-files/design/plus-boards/`: Caleb edits the canvas himself. Adds the canvas to `docs/SOURCES.md` if it isn't there.
  3. **The package.** `flutter pub add in_app_purchase_storekit` (newest that the repo's Flutter takes; 0.4.14 or later, for Apple's Manage sheet). Nothing calls it yet.
  4. **Icons.** Adds to `assets/icons/` and `app_icons.dart` the icons the boards draw that the app lacks (the theme swatch, the "more room" mark, the arrow that leaves the app). For Search it uses `assets/icons/search.svg` and its `AppIcons` entry from pull request 195 (`search-1/open-result`): already in `dev` if 195 has merged, else copied from that branch unchanged and said so in the pull request.
  5. **The pass as the phone reads it,** in `lib/features/plus/pass/`:
     - `GroupPass`: `state` (none, active, grace, lapsed), `plan` (yearly, monthly), `buyerId`, `buyerName`, `isBuyer`, `buyerInGroup`, `until`, `renews`, `test`, `since`.
     - `PassRepository`, an interface, and `SupabasePassRepository`: `pass(groupId)` calls `group_plus` and reads `since` from `group_passes.created_at` of the same pass; `startPurchase(groupId)` calls `start_plus_purchase` and answers `{token, yearlyId, monthlyId}`, or the failures `alreadyOn` (RD094) and `noSlot` (RD095); `setTestPass(groupId, state)` calls `set_test_plus`; `paidGroups()` reads the passes the caller pays for that still renew and haven't ended, test passes included, with each group's name.
     - `groupPassProvider(groupId)`: reads `pass`, and reads again whenever `liveGroupLimitsProvider` would (a pass changing live, the screen showing again, the app coming to the front). A fake in `test/support/`.
  6. **The store,** in `lib/features/plus/store/`:
     - `PlusStore`, an interface: `canBuy`; `products(yearlyId, monthlyId)` answering each product's id and Apple's price words, or null for one Apple doesn't have; `buy(productId, token)`; `restore()`; `manage()`; and `events`, a stream of `turnedOn`, `waiting`, `failed`, `cancelled` and `nothingToRestore`.
     - `StandInPlusStore`: $24.99 a year and $2.99 a month; `buy` calls `setTestPass(groupId, active)` and sends `turnedOn`; `restore` sends `nothingToRestore`. `NoPlusStore`: `canBuy` false, for Android and for a release build until S lands.
     - `plusStoreProvider`: the stand-in in a debug build on iPhone, `NoPlusStore` otherwise. Guarded on `kReleaseMode` in a shape `scripts/check_release_guards.py` knows; the script and `scripts/selftest.py` learn the stand-in store the way they know the stand-in sign-in.
     - `plusStoreWatchProvider`, empty for now, read once in `lib/app.dart`. S fills it to hear Apple from the moment Rounds opens.
  7. **What Group settings shows,** in `lib/core/config/`: `plusBuyOpenProvider` (which group's Buy screen is open, if any) and `groupShowsPlusProvider(groupId)`: the same answer as `groupHasPlusProvider`, except that a yes arriving while that group's Buy screen is open is held until it has closed and `durationBase` has passed. With tests.
  8. **The pages and their addresses.** In `app_routes.dart`, `app_router.dart` and `app_tabs.dart`: the Buy screen for a group, a page that rises over the tabs as the crew chat's does (`risePage`); the pass page and the Nudge voice page, each under every way into Group settings (Crew, Your profile, Your groups, Settings), added through `_groupSettingsPage`. Each opens an empty screen file that its part then owns: `lib/features/plus/buy/buy_screen.dart` (B), `lib/features/plus/pass_page/pass_screen.dart` (C), `lib/features/nudge_voice/nudge_voice_screen.dart` (A2).
  9. **`openRoundsPlus` stays as it is.** The crew chat's locked line keeps opening Group settings until the Buy screen is real. The Join points it at the Buy screen.
  10. **Four empty spots for the split,** in `lib/features/pass_split/`, each a widget that shows nothing yet: `PassSplitOffer(groupId)` for the thank-you, `PassSplitRow(groupId)` for the pass page, `PassCostMenu(expenseId)` for the opened cost, and `PassSplitAsksSlot(groupId)` for Home, which G places beside both `SplitOffersSlot`s in `home_plans.dart`.
- **Owns:** `lib/features/plus/pass/`, `lib/features/plus/store/`, the empty files named above, `lib/core/config/plus_buy_open.dart` and `group_shows_plus.dart`, `design/` (the Rounds+ boards and motions), `pubspec.yaml` and `pubspec.lock`, the new icons, `scripts/check_release_guards.py` and `scripts/selftest.py`, `docs/sprints/plus-plan.md`, `docs/sprints/plus-1-part-g.md`, tests beside all of these.
- **Touches, a line or two each:**

  | File | Whose | The change |
  | --- | --- | --- |
  | `lib/core/navigation/app_routes.dart`, `app_tabs.dart`, `app_router.dart` | `hidden-1`, `themes-1` C, `search-1` | New addresses and pages. The second to merge keeps both |
  | `lib/features/home/home_plans.dart` | `photos-2` C | `PassSplitAsksSlot` beside each `SplitOffersSlot` |
  | `lib/app.dart` | nobody now | One line reading `plusStoreWatchProvider` |
  | `lib/core/widgets/icons/app_icons.dart`, `design/INDEX.md`, `design/index.json` | everyone, at the end | New entries |

- **Leaves alone:** `lib/features/manage/`, `lib/main.dart`, `lib/features/photos/`, `lib/features/app_icon/`, the strings file (G adds no words), `docs/built-boards.json`, the goldens.
- **Gives the other parts:** every name in steps 5 to 10.
- **Done when:** `python3 scripts/check_all.py` and `flutter analyze` are clean; the Flutter tests pass with no golden changed; `scripts/selftest.py` proves a release build can't reach the stand-in store; a debug build still opens and behaves as before.
- **Phone check:** none.

### `plus-1` Part B · The Buy screen and the thank-you

- **Builds:** Builds 3 and 5; the Android half of 6.
- **Boards:** `V2PlusBuy`, `V2PlusBuyMonthly`, `V2PlusBuying`, `V2PlusThanks`, `V2PlusBuyFailed`, `V2PlusBuySlow`, `V2PlusBuyPending`, `V2PlusTaken`, `V2PlusRestoreNone`, `V2PlusRestored`, `V2PlusBuyAgain`, `V2PlusDroidBuy`, `V2PlusBuyLarge`, `V2PlusBuyLargeEnd`. `V2PlusBuyApple` is Apple's own sheet, for reference only. **Motions:** 66 and 67.
- **How it goes**
  1. The screen opens for one group, from the row (C) or from Renew. It marks `plusBuyOpenProvider` while it shows.
  2. It calls `startPurchase(groupId)`. `alreadyOn` shows `V2PlusTaken`, with who has it from `groupPassProvider`. `noSlot` shows the line of `V2PlusBuyFailed`.
  3. It asks `PlusStore.products` for the two ids. Yearly is picked first. The button reads "Get Rounds+ for {Apple's price} a year" or "a month". No products: Decided 15.
  4. The button calls `PlusStore.buy(productId, token)`. Then, from `events`: `cancelled` changes nothing; `failed` shows "That didn't go through. You weren't charged."; `waiting` shows `V2PlusBuyPending`; anything else leaves the button working ("Turning on Rounds+", `V2PlusBuying`).
  5. **The thank-you comes when `groupHasPlusProvider(groupId)` turns yes,** whichever way the news arrives. Motion 67 plays: one light tap as the faces start, at most seven faces and then "+3". If it hasn't turned yes ten seconds after paying, `V2PlusBuySlow`.
  6. The thank-you lists the good first things that lead somewhere (Decided 19), places `PassSplitOffer(groupId)` above them, and has "In Group settings, everyone sees 'Rounds+ is on Sam'." Done and Close go back to Group settings.
  7. Restore calls `PlusStore.restore()`. If the group turns on, the Buy screen closes and Group settings shows the toast "Rounds+ is back on for {group}." (`V2PlusRestored`). `nothingToRestore` shows "No Rounds+ found on this Apple account."
  8. After Rounds+ has ended the same screen reads "It ended on Nov 15. Everything's still here." (`V2PlusBuyAgain`).
  9. Where `PlusStore.canBuy` is false: `V2PlusDroidBuy`, with no price, no Restore and Close as its button.
  10. Terms and Privacy open the website's pages, as Settings does. Pulling the screen down closes it, as Motion 53's does.
- **Server calls:** `start_plus_purchase` and `group_plus`, both through G's repository. It never calls `apple-notices`; the store does.
- **Owns:** `lib/features/plus/buy/` (the screen G left empty, its parts, its controller, the thank-you), `lib/core/theme/plus_buy_amounts.dart`, the three example photos the fan draws (`assets/photos/`, added beside the ones there), words under the prefix `plusBuy`, tests beside them.
- **Leaves alone:** `lib/features/plus/store/` (S), `lib/features/manage/`, `lib/features/pass_split/`, the nav files.
- **Gives the Join:** the Buy screen closing with what happened (bought, restored, nothing), for C's row to play Motion 68.
- **Done when:** lines 6, 8 and 9 for its screens. Widget tests walk every state above with a fake store and a fake repository; light and dark, and the small phone at the largest text (`V2PlusBuyLarge`); Reduce Motion gets one fade with the confetti already down; no fixed heights.
- **Phone check, in its notes for the Join:** on an iPhone simulator with the stand-in, open the Buy screen by its address (C's row isn't there yet), switch plans, buy, see the thank-you, close.

### `plus-1` Part C · The pass in Group settings

- **Builds:** Builds 4, 6 and 7 as Group settings shows them; the debug half of 8.
- **Boards:** `V2PlusManageFree`, `V2PlusManageOn`, `V2PlusManageMember`, `V2PlusManageLapsed`, `V2PlusPass`, `V2PlusPassMember`, `V2PlusPassGrace`, `V2PlusPassEnding`, `V2PlusPassLeft`, `V2PlusDroidManageFree`, `V2PlusDroidPass`. **Motion:** 68.
- **How it goes**
  1. **One row on top of Group settings,** over the first list, for every member: `ManagePlusRow(groupId)`. No Rounds+: the Rounds mark and the word Rounds+, nothing else, opening the Buy screen. On: the On chip, "On you · renews Jan 9, 2028" or "On Sam · renews…", opening the pass page. Ended: the yellow line "Rounds+ ended on Nov 15 · Nothing was deleted." with Renew, which opens the Buy screen.
  2. It reads `groupShowsPlusProvider` and `groupPassProvider`. When the Buy screen closes after a purchase, On pops in and the second line opens (Motion 68). Nothing plays on anyone else's phone, or when Rounds+ ends.
  3. **The pass page:** who it is on and since when; Plan (the buyer only); Renews, Ends, or "Stays on until"; "Manage with Apple" for the buyer (`PlusStore.manage()`), which reads "Keep Rounds+" when renewal is off; "What {group} has", six lines, three of which open something (Decided 19). `PassSplitRow(groupId)` sits between Renews and Manage.
  4. **Its states:** yours, someone else's ("Sam pays Apple. Only Sam can change it."), Apple couldn't charge you (the buyer only, "Fix it" opens Apple's sheet), renewal off, the buyer has left, and Android's, which has no Manage.
  5. **A debug-only control,** "Test pass" with off, active, grace and lapsed (`setTestPass`), under the row and at the foot of the pass page. It lives inside C's own files, is guarded like the stand-in store, and never shows in a board shot.
  6. `hidden-1`'s test that opens a free group's screens (`test/features/rounds_plus/free_group_sees_nothing_test.dart`): Group settings is now allowed exactly one "Rounds+", this row's. Every other screen stays at none.
- **Server calls:** `group_plus`, `group_passes` (the day it started, and live changes), `set_test_plus`, all through G's repository.
- **Owns:** `lib/features/plus/manage/` (the row, the yellow line, the debug row), `lib/features/plus/pass_page/`, `lib/core/theme/plus_pass_amounts.dart`, words under `plusPass`, tests beside them, and the one test of `hidden-1`'s named above.
- **Touches:**

  | File | Whose | The change |
  | --- | --- | --- |
  | `lib/features/manage/manage_owner_body.dart`, `manage_member_body.dart` | `themes-1` C | One line each: `ManagePlusRow` between `ManageHeader` and the first `AppListGroup`, and its import |
  | `lib/features/manage/manage_screen.dart` | nobody now | Pull down to refresh also reads the pass again |

- **Leaves alone:** the Theme row (`themes-1` C), `album_manage_row.dart` (`hidden-1`; the Join changes one line of it), the Nudge voice row (A2), `ask_first_sheet.dart` and `manage_flows.dart` (D).
- **Done when:** lines 4, 6 and 8 for its screens. Widget tests for each state as the buyer, a member, on Android, and for a person in two groups where one has Rounds+; the row is one plain word for a free group; light and dark; largest text.
- **Phone check, for the Join:** in a debug build, turn the test pass on and off and watch the row, the pass page and the rows that come and go.

### `plus-1` Part D · Leaving while you pay

- **Builds:** the phone's side of Done when 7 and Decided 3.
- **Boards:** `V2PlusLeave`, `V2PlusDelete`, `V2PlusDeleteAccount`. No motion.
- **How it goes:** the three sheets that already ask first ("Leave The Usuals?", "Delete The Usuals?", "Delete your account?") gain a yellow line when the person pays for a pass that still renews: "Apple keeps charging you" with what happens next and an "Open Apple" button (`PlusStore.manage()`). It doesn't block: the red button still works. Leaving reads "{group} keeps Rounds+ until Jan 9." Deleting your account names the groups you pay for (`paidGroups()`, Decided 20).
- **Server calls:** `group_plus` and `paidGroups()`, through G's repository.
- **Owns:** `lib/features/plus/leaving/`, `lib/features/manage/ask_first_sheet.dart` (one new optional spot above the buttons), `lib/features/manage/manage_flows.dart` (`leave` and `delete`), `lib/features/settings/delete_account_flow.dart`, words under `plusLeaving`, tests beside them, and the board shots of its three boards (`test/board_shots/plus_1_leaving_shots.dart`, its goldens, its rows in `docs/built-boards.json`).
- **Leaves alone:** the manage bodies, `settings_screen.dart` (`themes-1` C), `settings_app_icon_row.dart` (`hidden-1`).
- **Done when:** line 7. The line shows for the buyer of a renewing pass and for nobody else, on all three sheets; the sheets are unchanged for everyone else (their goldens don't move).
- **Phone check, in the pull request:** in a debug build, turn a test pass on for a group (a database call until C's debug row exists; the part note gives it), then open Leave group as a member who "pays", Delete group as an owner who does, and Delete account. Cancel each.

### `plus-1` Part S · Apple's store

The one part that talks to Apple. It can be written and tested against a fake now, and proven only by the close's sandbox steps.

- **Builds:** Builds 3's purchase and restore, for real.
- **How it goes**
  1. `StoreKitPlusStore` implements `PlusStore` with `in_app_purchase_storekit`, StoreKit 2 (the app's minimum is iOS 15, so it is always there).
  2. `buy` buys the product with the token as the purchase's `applicationUserName`, which the package hands Apple as the account token. It must be that id, unchanged.
  3. Every purchase Apple hands the app, bought, renewed or restored, is posted as `{"signedTransaction": <the purchase's server verification data>}` to `/functions/v1/apple-notices`. `{"status": "recorded"}` means the server has it: only then is the purchase finished with Apple, and `turnedOn` sent. If the post fails it is tried again, and again the next time Rounds opens, since an unfinished purchase comes back.
  4. A purchase waiting on a parent sends `waiting`. An error sends `failed`. Closing Apple's sheet sends `cancelled`.
  5. `restore` asks Apple to sync, posts what comes back, and sends `nothingToRestore` if nothing was recorded.
  6. `manage` opens Apple's subscription sheet (`showManageSubscriptions`), or the link `https://apps.apple.com/account/subscriptions` if it can't.
  7. `plusStoreWatchProvider` listens to Apple from the moment Rounds opens, so a renewal or an approved Ask to Buy reaches the server with nobody on the Buy screen.
  8. `plusStoreProvider` becomes: on iPhone, Apple's store; in a debug build only, the stand-in when Apple has neither product (a simulator, or before the products exist). A release build never falls back. Android stays `NoPlusStore`.
  9. Before coding, check the package's current readme and changelog for the three things this leans on: the account token, the server verification data being Apple's signed transaction under StoreKit 2, and the Manage sheet.
- **No StoreKit test file on the app's scheme.** It would make a debug run on a real iPhone buy from the Mac, and the server refuses those.
- **Server calls:** `apple-notices` only (its `README.md` is the contract).
- **Owns:** `lib/features/plus/store/` from G's merge on, `docs/sprints/plus-1-part-s.md`, tests beside them with a fake of the package's platform.
- **Leaves alone:** every screen. `lib/main.dart`. The server.
- **Done when:** tests cover a purchase, a renewal arriving at launch, a restore, Ask to Buy, an error, a cancel, a post that fails and is sent again, and a purchase never being finished before the server recorded it. Done when 1 to 3 themselves are the close's.
- **Phone check, in the pull request:** a debug build on a simulator still walks the Buy screen with the stand-in. The real check is listed for the close.

### `plus-1` Join and Close

**Join** (`plus-1/pass`, after B and C are pushed): merges both and `dev`; plays Motion 68 from the Buy screen's close; points `openRoundsPlus` (`lib/features/photos/locked/open_rounds_plus.dart`, the crew chat's locked line) at the Buy screen and changes its test (`test/features/photos/locked/open_rounds_plus_test.dart`) to say so; switches `AlbumManageRow` to `groupShowsPlusProvider` (one line), and the Theme row too if `themes-1` is in `dev`, else leaves that line for the `themes-1` Join or this close; adds "Pick a theme" and the pass page's Theme line the same way; makes the board shots for B's and C's boards (`test/board_shots/plus_1_pass_shots.dart`), their goldens and their rows in `docs/built-boards.json`; writes the phone steps. One pull request, "Rounds+ 1 · The pass".

**Close** (`plus-1/close`): as the template says, with the RLS audit and a review against this plan. Its phone steps are the list under "What waits on Apple", plus Part D's three sheets and "Open Apple" after a real purchase, plus one check that `pass_cost` holds Apple's price. If the agreement isn't active when everything is merged, the close does its checks, writes the steps, and says they wait.

### `plus-2` Part A1 · The voice on the server

- **Builds:** `plus-2` Builds 2, the server's half.
- **Boards, for the words only:** `V2NudgeVoiceWords` (every nudge in three voices), `V2NudgeVoicePushPlayful`, `V2NudgeVoicePushDry`. Read them from the live canvas, not from the scripts.
- **Does**
  1. **Table `group_nudge_voices`:** the group, the voice (`standard`, `playful` or `dry`), who picked it, when. Row-level security on, members read, nobody writes directly.
  2. **`set_nudge_voice(group_id, voice)`:** the owner only (RD021), a Rounds+ group only (RD105). **`nudge_voice(group_id)`:** the voice that counts now for a member: the pick while the group has Rounds+, `standard` otherwise. The pick is kept when Rounds+ ends (Decided 23).
  3. **The voice goes onto each nudge as it is written:** a trigger on `notifications`, before a row is added, puts `voice` into `data` for the kinds `rsvp_nudge`, `event_nudge`, `poll_nudge`, `santa_nudge` and `balance_nudge` when the row has a group and that group's voice isn't `standard`. A one-off has no group and stays Standard. **Not by rewriting `notify_people`:** Part N may change that function at the same time.
  4. **The push's words:** 32 new strings in `app_en.arb`, each today's key with `Playful` or `Dry` on the end, for the 16 nudge bodies (`pushRsvpNudgeBody`, `pushPollNudgeBody`, `pushSantaNudgeBody`, `pushBalanceNudgeBody`, and the twelve `pushNudge…Body` keys). Word for word from `V2NudgeVoiceWords`, with Decided 25 for the one it lacks. Titles don't change. Then `python3 scripts/export_push_words.py`. `send-push` picks the key with the row's voice and falls back to today's key when the voice is missing or unknown.
  5. Names in `docs/names.json`; the table's row in the spec (Caleb's yes is this approval); the lists other tests keep of tables and definer functions.
- **Gives A2:** the two functions, and `data.voice` on a nudge's row.
- **Owns:** one new migration (dated after every one in `dev` when written), `supabase/tests/nudge_voice_test.sql`, `supabase/functions/send-push/` (the words' pick and its tests), the 32 push strings and the generated `push_words.json`, `docs/names.json`, the spec rows, `docs/sprints/plus-2-part-a1.md`.
- **Leaves alone:** `notify_people`, the six money functions, anything under `lib/` but the strings file.
- **Done when:** the database tests show: only the owner sets it; a free group can't; a nudge written in a Playful group carries `playful`; the same group after Rounds+ ends writes none, and writes it again after a renewal; a one-off's nudge carries none; a member of another group can't read the pick. `send-push`'s tests show every nudge body in each voice, and that names, times, amounts and things to bring are untouched. `/rls-audit` run. `check_all.py` clean, with the push words check.
- **Phone check:** none; A2's.

### `plus-2` Part A2 · The Nudge voice row, the picker and the bell

- **Builds:** `plus-2` Builds 2, on the phone.
- **Boards:** `V2NudgeVoiceRow`, `V2NudgeVoice`, `V2NudgeVoicePlayful`, `V2NudgeVoiceDry`, `V2NudgeVoiceFailed`. **Motion:** 69.
- **How it goes**
  1. **The row** in Group settings, right under Nudges: "Nudge voice · How nudges sound." with the voice's name. Only the owner sees it, and only while `groupShowsPlusProvider` says yes; it opens and closes with `Unfold`, as the Album row does.
  2. **The page** (the file G left empty): "How Rounds words its nudges in {group}.", three sample nudges, the three voices with their one-line descriptions, and "Everyone in {group} gets nudges this way. Only the owner can change it."
  3. A tap picks: the check pops in, the three samples change their words one after another and never change size (each keeps room for its longest words), and it saves at once (`set_nudge_voice`). A save that fails puts the check and the words back and shows "Couldn't change the voice. Try again." Reduce Motion: one fade.
  4. **The bell:** a nudge whose row carries a voice reads as Decided 26. Everything else in the bell is untouched.
- **Server calls:** `nudge_voice` and `set_nudge_voice`, through its own repository.
- **Owns:** `lib/features/nudge_voice/` (the page, the row, the samples, the repository and its fake), `lib/features/inbox/inbox_words.dart`, `inbox_item.dart` and `inbox_row_reader.dart` (reading `voice`), `lib/core/theme/nudge_voice_amounts.dart`, words under `nudgeVoice`, tests beside them, and the board shots of its five boards (`test/board_shots/plus_2_nudge_voice_shots.dart`, goldens, `docs/built-boards.json`).
- **Touches:** `lib/features/manage/manage_owner_body.dart` (`themes-1` C's): one line, the row after `ManageNudgesRow`.
- **Leaves alone:** `manage_nudges_row.dart`, the nudge buttons and their toasts (`lib/features/nudge/`), `send-push`.
- **Done when:** the piece's line: it matches its boards, a free group and a member don't see the row, and after a lapse the row is gone and nudges are Standard. Widget tests for the pick, the failed save, the samples keeping their size, and the bell in each voice.
- **Phone check, in the pull request:** in a debug build with a test pass on, pick Playful, nudge a second test person, and read the push and the bell on their phone.

### `plus-3` Part N · Telling people, and renewals

- **Builds:** the server's half of `plus-3` Builds 2 and 4, left open by Part A (its note A11).
- **Boards, for the words only:** `V2PlusSplitPush`, `V2PlusInbox`, `V2PlusRenewAsk`.
- **Does**
  1. **A split tells everyone in it but the buyer:** one `notifications` row each, of a new kind `pass_split`, in the group, with the buyer's name, how many people, and that person's share in cents. Written inside `split_pass_cost`. Undoing a split removes those rows, so the bell never asks for a share that is gone. The push: the group's name as its title, and "{name} split Rounds+ among {count} of you. Your share is {amount}." It follows the Balance reminders switch, and goes only to phones at or above a new `app_config` version setting (Decided 29, 35), as the crew pushes do.
  2. **A monthly pass stops asking after one "Not this time":** `close_pass_split_ask` on a monthly charge marks the pass, and `pass_split_asks` then leaves out that pass's later renewals. The buyer can still split from the pass page. A yearly pass asks once at each renewal, as now.
  3. **`pass_split_asks` also answers who shared it last time** (`last_user_ids`, `last_people_count`, empty when the charge before wasn't split), for "Last time, 7 of you shared it" and for opening with the same people.
  4. No push to the buyer at a renewal: the card on Home is the ask.
  5. Names, the spec's two additions (the kind, the setting), the tests' lists, the two push strings and `push_words.json`.
- **Gives M and B:** the kind `pass_split` and its `data`; the new columns of `pass_split_asks`.
- **Owns:** one new migration, `supabase/tests/pass_split_notice_test.sql`, `send-push`'s words, switch and version tests for the new kind, `docs/names.json`, `docs/sprints/plus-3-part-n.md`.
- **Leaves alone:** the six grouped money functions (if one must change, use its `with_group_costs` signature, Part A's note). The nudge kinds and the trigger A1 adds.
- **Done when:** database tests show each person in a split but the buyer gets one row, with their own share; an old phone is sent no push; a monthly "Not this time" ends the asking and a yearly one doesn't; a renewal's ask names last time's people. `/rls-audit` run.

### `plus-3` Part M · Money shows the pass's cost

- **Builds:** `plus-3` Builds 1 and 3, on the phone.
- **Boards:** `V2PlusMoney`, `V2PlusMoneyMember`, `V2PlusCost`, `V2PlusCostMember`, `V2PlusSettle`, `V2PlusInbox`. **Motion:** 71's first half, a share marked paid, which is today's motion for any cost: nothing new to build.
- **How it goes**
  1. `SupabaseMoneyRepository` sends `with_group_costs: true` on the six grouped calls for a group (not for a one-off). Rows gain a kind, event or pass; a pass's row has no event, so the event's id and title become optional in the models and in `money_rows.dart`.
  2. **In lists** a pass's cost reads "Rounds+" with the Rounds mark, and under it "{group} · $24.99". **Opened,** it is "Rounds+ for {group}", "Yearly · You paid Apple on Jan 9", the amount, "Split evenly between 7 · $3.57 each" (or without "evenly" when shares differ), who is in, and for the buyer "Everyone has Rounds+, paid or not." It has no event to go to, and its menu is `PassCostMenu`, not an event cost's.
  3. **Settle up** lists it as "Rounds+ for {group} · Yearly · $24.99 split 7 ways", with "You have Rounds+ either way. Rounds never touches the money."
  4. Its stand-in note from the server is never shown; the words come from the strings file.
  5. **The bell:** the new kind `pass_split` reads "{name} split Rounds+ among 7 of you. Your share is $3.57." with Pay, which opens Settle up with the buyer. Tapping its push opens the same.
  6. Balances, Nudge, mark as paid, Undo and Home's balances need nothing else: the server already counts the cost.
- **Server calls:** `money_balances`, `money_activity`, `balance_items`, `mark_paid`, `undo_mark_paid`, `send_balance_nudge`, each with `with_group_costs`; `expenses` for the opened cost.
- **Owns:** `lib/features/money/`, `lib/features/money_tab/`, `lib/features/expense/`, `lib/features/settle/`, in `lib/features/inbox/` only what the new kind needs (`inbox_item.dart`, `inbox_row_reader.dart`, `inbox_words.dart`, `inbox_row.dart`), `lib/core/pushes/push_kind.dart` and `push_target.dart`, words under `passCost`, tests beside them, and the board shots of its six boards (`test/board_shots/plus_3_money_shots.dart`, goldens, `docs/built-boards.json`).
- **Shares `lib/features/inbox/` with A2:** both add a field to `inbox_item.dart` and a case to `inbox_words.dart`. The second to merge keeps both.
- **Leaves alone:** `lib/features/home/` (`photos-2` C), `lib/features/pass_split/` (B), `lib/features/split/`, the event's Costs card.
- **Done when:** with a split test charge on the local stack, the buyer and a member each see the boards' Money, opened cost and Settle up; marking paid and Undo work as for an event's cost; every existing Money golden is unchanged; a one-off's Money is unchanged.
- **Phone check, in the pull request:** before B exists a split can only be made with a database call (the part note gives it); then walk Money as the buyer and as a member.

### `plus-3` Part B · The offer, the split screen and the renewal card

- **Builds:** `plus-3` Builds 2, 4 and 5, on the phone.
- **Boards:** `V2PlusThanksSplit`, `V2PlusSplit`, `V2PlusSplitLeftOut`, `V2PlusSplitUneven`, `V2PlusSplitOne`, `V2PlusSplitFailed`, `V2PlusThanksDone`, `V2PlusPassSplit`, `V2PlusPassShares`, `V2PlusRenewAsk`, `V2PlusSplitLarge`. **Motions:** 70, and 71's second half (the renewal card).
- **How it goes:** it fills G's four empty spots.
  1. **`PassSplitOffer`** (the thank-you): "Split the cost? $24.99 among 7 is $3.57 each." with Split it and Not this time, only for the buyer and only while `pass_cost` says the charge is open. After a split it becomes "Split among 7 · $3.57 each. It's in everyone's Money tab." Not this time closes the card and nothing else.
  2. **The split screen** rises from the bottom: what Apple charged, which can't be typed; everyone in the group as a tile, all in; a tap leaves someone out and every share changes in place; "Change the shares" opens the list where one amount is typed and the rest even out, and "Make it even" goes back. Leftover cents go to the buyer. With nobody else in, the button reads "Pick a friend to split with" and is off. It sends each person's amount to `split_pass_cost`. A failure keeps the screen up with "Couldn't split it. Try again."
  3. **The page underneath changes only once the screen is all the way down** (Caleb's pick on Motion 70).
  4. **`PassSplitRow`** (the pass page): "Split the cost · Share $24.99 with {group}." while it is open; then "Split among 7 · 2 of 6 paid you back. $14.28 left", opening the cost.
  5. **`PassSplitAsksSlot`** (Home): one card per renewal waiting in `pass_split_asks` for this group (Decided 30, 31). Split it opens the split screen with last time's people still in the group. Not this time calls `close_pass_split_ask`. The card comes and goes as the split offer cards beside it do.
  6. **`PassCostMenu`** (the opened cost): "Change the split" and "Undo the split" for the buyer while `can_unsplit` (Decided 32).
- **Server calls:** `pass_cost`, `pass_split_asks`, `split_pass_cost`, `unsplit_pass_cost`, `close_pass_split_ask`, through its own repository. The contract is in `docs/sprints/plus-3-part-a.md`, "For the other parts", and Part N's note.
- **Owns:** `lib/features/pass_split/` from G's merge on, `lib/core/theme/pass_split_amounts.dart`, words under `passSplit`, tests beside them, and the board shots of the boards that are its own screen (`V2PlusSplit` and its four states, `V2PlusSplitLarge`, `V2PlusRenewAsk`).
- **Leaves alone:** the thank-you and the pass page themselves (`plus-1` B and C place its spots), `lib/features/home/`, `lib/features/split/`, Money (M).
- **Done when:** on the local stack a buyer splits a yearly test charge among four and the server holds four shares that add up; leaving people out and uneven shares add up to the cent; a second test charge shows one card on Home and "Not this time" ends it; a member never sees any of it. Largest text on a small phone (`V2PlusSplitLarge`).
- **Phone check, in the pull request:** the split screen from Home's renewal card (make a renewal by turning the test pass on twice). The offer on the thank-you and the row on the pass page appear once `plus-1`'s Join is merged; the close walks them.

### `plus-2` Close and `plus-3` Close

As the template says. The `plus-3` close also makes the board shots that need two parts' screens together (`V2PlusThanksSplit`, `V2PlusThanksDone`, `V2PlusPassSplit`, `V2PlusPassShares`), and checks on a real sandbox purchase that the amount to split is Apple's price.

## What follows the approval

- This file is `plus-plan.md` in the project files. `plus-1` G commits it to the repo unchanged. `2.0-plan.md` needs no change.
- The coordinator hands out `plus-1` G, `plus-2` A1 and `plus-3` N at once, and the rest as their "Starts after" comes true.
- Notion: a Decisions row for the approval, and the plan's link on the Rounds+ scope page.
