# Rounds+ piece 1 · Part G · Groundwork

Built Dec 27, 2026 on `plus-1/groundwork`, from `docs/sprints/plus-plan.md` with amendment 2 (approved by Caleb, Dec 27, 2026), Part G. Cut from `dev` at `0ff411a`, with `hidden-1` (pull request 194) and `search-1` (pull request 195) merged in: `plus-plan.md` stays this part's, the newer, and the navigation files and `app_icons.dart` hold both sets of lines. Pull request into `dev`: "Plus 1 · Part G: groundwork".

The close folds this note into the piece's own note. `plus-1` B, C, D and S, `plus-2` A2, and `plus-3` M and B start once this is in `dev`.

## What was built

Nothing a person sees. What two or more parts would otherwise both write.

- **The plan in the repo,** `docs/sprints/plus-plan.md`, unchanged from the project files.
- **The boards in `design/`.** 55 boards, their dark twins and Motions 66 to 71, copied by script from the live canvas "Rounds · Rounds+" at version `1798410708-fa10`, each checked against the canvas's own checksum. Listed in `design/INDEX.md` and `design/index.json` (pieces `plus-1`, `plus-2`, `plus-3`), and the canvas in `docs/SOURCES.md`.
- **The package `in_app_purchase_storekit`** (0.4.17+1). Nothing calls it yet.
- **Six icons:** `theme`, `chatSquare`, `moreRoom`, `twinkle`, `leavesApp`, and `search`, taken unchanged from pull request 195, which has since merged.
- **The pass as the phone reads it,** in `lib/features/plus/pass/`.
- **The store,** in `lib/features/plus/store/`: the interface, the stand-in for a debug build on an iPhone, and the store that sells nothing.
- **What Group settings shows,** in `lib/core/config/`: `plus_buy_open.dart` and `group_shows_plus.dart`.
- **The pages and their addresses:** the Buy screen over the tabs, and the pass page and Nudge voice under every way into Group settings. Their screens are empty.
- **Four empty spots for the split,** in `lib/features/pass_split/`. Home places one of them.
- **The release check** (`scripts/check_release_guards.py`) knows the stand-in store, and `scripts/selftest.py` proves it with four ways to break it.

Files outside the ones this part owns:

| File | The change |
| --- | --- |
| `lib/core/navigation/app_routes.dart`, `app_router.dart`, `app_tabs.dart` | The three addresses and pages |
| `lib/features/home/home_plans.dart` | `PassSplitAsksSlot` beside each `SplitOffersSlot` |
| `lib/app.dart` | One line reading `plusStoreWatchProvider` |
| `lib/core/widgets/icons/app_icons.dart` | The six icons, at the end |
| `docs/SOURCES.md` | The canvas's row |
| `test/support/app_harness.dart` | Two parameters, `passes` and `plusStore` (G9) |

## What was left out, and why

- **Every screen,** and every word. B, C and A2 build them.
- **`openRoundsPlus`** still opens Group settings, as the plan says. The Join points it at the Buy screen.
- **`docs/built-boards.json` and the goldens.** No board is built here.

## Schema changes

None.

## Decisions made along the way

All defaults, waiting on Caleb. None changes what anyone sees.

- **G1: a product carries its price as a number too** (`PlusProduct.amount`), beside Apple's words. "Save 30%" is worked out from Apple's two prices (Decided 14), and words can't be compared.
- **G2: the stand-in store buys for the group whose Buy screen is open.** `buy` is given a product and a token, and only the server can read a token. With no Buy screen open it says `failed`.
- **G3: `plusBuyOpenProvider` counts the Buy screen as up until it is all the way down:** `closing` starts the `durationBase` wait, and the provider empties after it. It also remembers whether the group had Rounds+ when the screen opened. So `groupShowsPlusProvider` is worked out from those two answers alone, and stays right while Group settings is covered and paused.
- **G4: "since" is found again on the phone.** `group_plus` doesn't say which pass it read, so the phone picks the same one by the server's own rule (`pass_since.dart`). It is empty if a pass changes in the moment between the two reads.
- **G5: reading the pass again is a second provider, `liveGroupPassProvider`,** used with `WhileShown` as the group's limits are. It keeps the limits current too, so a screen needs only that one.
- **G6: `setTestPass` takes a `PassState`,** and `none` takes the test pass away (the server's `off`).
- **G7: the pass page and Nudge voice get the group as `ManageScreen` does:** its id from Your groups, null for the selected group everywhere else.
- **G8: two icons the plan doesn't name,** `chatSquare` and `twinkle`. The Buy screen and the pass page draw them, and the nearest ones in the app differ.
- **G9: the fakes are wired into the shared test harness,** and there is a fake store as well as the fake repository. B, C, D and S all need both.
- **G10: `PassSplitAsksSlot` also takes `padding`,** as the slots beside it do, since `plus-3` B leaves Home's files alone.

## Names added or changed

None in `docs/names.json`: no table or server function.

## For the other parts

| Read | For |
| --- | --- |
| `ref.watch(groupPassProvider(groupId))` | An `AsyncValue<GroupPass>`: the pass, kept, so a page shows it at once the second time |
| `WhileShown(listen: liveGroupPassProvider(groupId), child: …)` | Round any screen that shows the pass. Reads the pass and the limits again as the crew chat does its limits |
| `ref.read(passRepositoryProvider)` | `pass`, `startPurchase`, `setTestPass`, `paidGroups`. Each failure is a `PassFailure` with a `kind`. D: call `pass` here for an answer that must be the latest |
| `ref.watch(plusStoreProvider)` | `canBuy`, `products`, `buy`, `restore`, `manage`, `events` |
| `ref.watch(groupShowsPlusProvider(groupId)).value ?? false` | C, A2 and the Join, for every row in Group settings that only a Rounds+ group has |
| `ref.read(plusBuyOpenProvider.notifier)` | B: `opened(groupId)` after the first frame, `closing(groupId)` as the screen starts to leave, on every way out. Without `opened` the stand-in store can't buy |

- **Addresses:** `AppRoutes.plusBuy(groupId)`, `AppRoutes.passOver(groupSettings)` and `AppRoutes.nudgeVoiceOver(groupSettings)`, where `groupSettings` is where Group settings is now (`GoRouterState.of(context).matchedLocation`).
- **Tests:** `pumpApp` and `appOnFakes` take `passes:` (`FakePassRepository`) and `plusStore:` (`FakePlusStore`). `FakePassRepository.onTestPass` lets a test turn the group's limits on, as the server would.
- **S:** `plusStoreProvider`'s first line must stay `if (kReleaseMode) return …;` or the guard in `scripts/check_release_guards.py` changes with it. `NoPlusStore` is what a release build has until then.
- **C:** the "Test pass" control needs its own guard in that script (`REACHES` and `GUARDS`).
- **B:** `AppIcons` also has `searchLight`, the glass at the exact weight the Buy screen's board draws. This part adds `search`, as the plan says.

**The second to merge keeps both:**

| With | In |
| --- | --- |
| `themes-1` C | `app_routes.dart`, and `app_tabs.dart`: its theme page joins the list in `_overGroupSettings()`, once, instead of its own `routes:` in three places |
| `photos-2` | `app_icons.dart`, `design/INDEX.md`, `design/index.json`, `home_plans.dart` |

## Known bugs and rough edges

- **Someone who left a group they still pay for isn't in `paidGroups()`.** The access rules show a pass only to the group's members. So Delete account won't name that group, though Apple keeps charging. Leaving the group warns them at the time (Part D). Showing buyers their own passes would be a small server change.
- **The stand-in's test pass is always yearly,** whichever plan was picked, since the server's switch makes only those.
- **Two live listenings while a screen shows the pass,** one for the limits and one for the pass. Passes change rarely.

## Done-when checks

| Line | How it was checked |
| --- | --- |
| `python3 scripts/check_all.py` and `flutter analyze` are clean | Ran, clean |
| The Flutter tests pass with no golden changed | See Checks |
| `scripts/selftest.py` proves a release build can't reach the stand-in store | Ran, 178 of 178: the guard taken away, the guard weakened, a second provider, and a use elsewhere are each rejected |
| A debug build still opens and behaves as before | The whole app opens in the tests on every tab. Not run on a simulator here; CI builds the Android debug app |

## Phone steps

None.

## Checks

- `python3 scripts/check_all.py`: clean (names, references, Dart, release guards, push words, 306 built boards, 304 once `hidden-1` took two out, 9 tour stops).
- `python3 scripts/selftest.py`: 178 of 178.
- `flutter analyze`: no issues.
- This part's own tests, `test/core/config` and the icons: 100 passed.
- The board shots, with every golden unchanged, and the tests of Home, Group settings, Your groups, Your profile, Settings, App icon, navigation, the theme and the docs: 1,477 passed, 4 skipped, none failed.
- The rest of the suite and the Android debug build were left to CI on the pull request, which was green before `hidden-1` merged.
- With `hidden-1` merged in: the three checks above again, and the tests of what both touch, 846 passed and 4 skipped.
- With `search-1` merged in: the three checks again, and the tests of search, navigation, Home and this part. The rest is CI's again.
- No database change, so no database tests.
