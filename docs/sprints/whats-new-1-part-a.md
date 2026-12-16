# What's new piece 1 · Part A · When it shows

Built Dec 16, 2026 on `whats-new-1/when-it-shows`, from `docs/sprints/whats-new-1-plan.md`, Part A, on Part G's head (`eaf7c99`). No pull request of its own: it joins with G, B and C on `whats-new-1/preview`.

The close folds this note into `docs/sprints/whats-new-1.md`.

## What was built

- **The memory** (Builds 1, Decided 4). `WhatsNewSeenStore` (`lib/features/whats_new/seen/whats_new_seen_store.dart`), kept by `PrefsWhatsNewSeenStore` under the preferences key `whats_new_seen`, beside `launch_seen`: the whole version (`1.6.0`), per phone. `MemoryWhatsNewSeenStore` is what an app started without `main.dart` keeps.
- **The rule** (Builds 2), one pure function, `whatsNewStart` (`seen/whats_new_rule.dart`). Due only when the installed version equals the cards' version and is above the one remembered; nothing remembered on a phone that has opened Rounds before counts as from before 1.6 (Decided 5). A new install is never due and remembers its own version. The build number never counts.
- **At start** (`readWhatsNewAtStart`, `seen/whats_new_seen.dart`), in `main.dart` before the first frame, after `launch_seen`: reads the installed version (`PackageInfoInstalledVersion`) and the memory, applies the rule, and writes a new install's version. `main.dart` then turns the preview on (`whatsNewOnProvider`) and hands over the result (`whatsNewSeenProvider`).
- **Seen the moment it appears** (Builds 4). `WhatsNewSeen.mark(version)` ends it for this open at once and writes the memory without being waited on. The gate's show marks it as it calls the opener; the Settings row marks it as it opens the deck.
- **The after-Home gate** (Builds 3), `lib/core/after_home/`:
  - `AfterHomeGate.arrived(context)` takes the open once: it asks each show in order, shows the first that is due, and completes with it once it has closed (null when nothing showed). Any later call shows nothing, so coming back from the background never shows anything.
  - Home tells it, in `home_screen.dart`, when Motion 25's arrival has ended (`_sinceOpened` completes on a cold start). Only a cold start that plays Motion 25 and lands on a group's Home reaches it. Home also reads the gate as soon as it is built on a cold start, so the gate watches from then on.
  - `PlainStartWatch` (`plain_start.dart`) says whether the open is still plain: the tabs are open (`RouteGate.tabsOpen`), `BroughtBack` has not been marked, and Home has stayed on top since the tabs opened.
  - `afterHomeShowsProvider` lists the shows, one line each; `afterHomeGateProvider` holds the gate for the life of the app.
- **What's new as a show,** `WhatsNewShow` (`seen/whats_new_show.dart`, `order` 20): due when turned on, due at start, and the app has cards.
- **The Settings row** (Builds 11, `V2SettingsWhatsNew`), in `settings_more_rows.dart`: the first row of the group with Help and contact, with the sparkle, "What's new" and "See what came in Rounds 1.6." (`settingsWhatsNewDetail(AppConfig name, release.shownVersion)`). It opens the deck with `fromSettings: true` and records the release as seen. It shows only while the app has cards (`whatsNewReleaseProvider`), so the group now shows when there is no help address but there are cards.
- **Providers** (`whats_new_providers.dart`): G's `whatsNewOnProvider` and `whatsNewOpenerProvider` as they were, and `whatsNewReleaseProvider` (`currentRelease()`, for tests to replace), `whatsNewSeenProvider` and `whatsNewShowProvider`.

## Decisions made along the way

- **A1** (default): **the beat is the opener's, not the gate's.** Part B's `WhatsNewOpener.open` waits Motion 46's beat (`duration-base`, Decided 8) itself when not opened from Settings, so the gate calls it as soon as Home's arrival ends and waits nothing. The release is recorded as seen as `open` is called, a beat before the deck rises, so a close in that beat counts as seen too.
- **A2** (default): **Home's arrival has ended when Motion 25's arrival does,** the controller Home already runs for Motion 23's pieces (`ArrivalSchedule.window` after the overlap opens). Home tells the gate only on a cold start that played Motion 25 (`startUpArrivalProvider`'s cue). So a start through sign-in, or one that lands inside a one-off's tabs, shows nothing and waits for the next plain open (Done when 5, Decided 6).
- **A3** (default): **a push that opens the app from closed doesn't mark `BroughtBack`** (`push_taps.dart` marks it only for a tap while open), so the gate doesn't rely on it alone. Leaving Home once the tabs are open spoils the open: the push's event page, No connection, Update required, or a tap on another tab before the deck. Back on Home later in the same open, nothing shows; the next plain open does. `push_taps.dart` is not this part's and is unchanged.
- **A4** (default): **when the memory or the installed version can't be read, nothing is due this open,** so a phone whose preferences don't work never sees the deck at every start. A memory that can't be written still ends it for the open.
- **A5** (default): **a remembered value that isn't a version counts as nothing remembered,** so it is due once, and a version remembered from later (a downgrade) is not due.
- **A6** (default): `AfterHomeGate.arrived` now takes the `BuildContext` it shows over and returns the show it showed (G7 left this to A). Its constructor keeps G's shape, with an optional `plainStart` (always plain when left out, as in G's seam test).

## How `tour-1` joins the gate

1. Make the tour's offer an `AfterHomeShow` with an `order` below `WhatsNewShow.place` (20), say 10: `isDue()` says whether the offer is still owed on this phone, `show(context)` shows it and completes once it has closed.
2. Add one line to `afterHomeShowsProvider` in `lib/core/after_home/after_home_providers.dart`: `ref.watch(tourOfferShowProvider),`.

The gate then shows the offer on its open, and What's new waits for the next plain open (Decided 7). A show that needs its own beat after Home's arrival waits it inside `show`, as What's new's opener does. `test/core/after_home/after_home_gate_test.dart` already proves an earlier show takes the open.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change. No strings added: the row uses G's `settingsWhatsNew` and `settingsWhatsNewDetail`.

## For the join

- **Settings' goldens change at the join, not here.** On this branch `currentRelease()` is still null, so the row hides and no golden changes. Once Part C's 1.6 cards are in, the row shows on every Settings screen that draws the Help group, so the join remakes the Settings goldens (`MvpSettings`, `DarkSettings` and any of `MvpSettingsEnd`, `MvpSettingsOff`, `MvpSettingsSignOut`, `MvpSettingsDelete` and their dark twins that change) with `flutter test --update-goldens test/board_shots/board_shots_test.dart` and lists each under "Look changes". The row should match `V2SettingsWhatsNew`.
- **`test/features/whats_new/whats_new_test_kit.dart`** has `sampleRelease()` and `FakeWhatsNewOpener`, for any test that needs a stand-in release or opener.
- **`test/features/whats_new/whats_new_seams_test.dart`** lost an unneeded `foundation.dart` import that `flutter analyze` flagged; if B or C made the same one-line change it merges cleanly.

## Known bugs and rough edges

- The update-from-1.5 path on a real build needs Decided 22's simulator check (install `v1.5.0`, open once, run the joined build over it): there is no test hook in the app for it.

## Done-when checks

- **1** (the rule's and the start's side): `whats_new_rule_test.dart` (an update from 1.5 is due once) and `whats_new_start_test.dart` (a plain cold start opens the deck once Home has arrived, once only, also with Reduce Motion). That it rises a beat after Home is B's.
- **2:** a new install is not due and remembers its version, and the next open of the same version is not due (`whats_new_rule_test.dart`); not due, nothing opens (`whats_new_start_test.dart`).
- **3:** a fixes-only update, skipped versions, a new build of the same version (`whats_new_rule_test.dart`).
- **4:** a cold start by a push shows nothing, also back on Home in the same open; a push tapped as Home arrives shows nothing; coming back from the background never shows it (`whats_new_start_test.dart`, and the gate's own tests).
- **5:** a start through sign-in shows nothing (`whats_new_start_test.dart`); setup and Allow notifications keep the tabs shut, so Home is never built there and the gate's watch needs `tabsOpen`.
- **6:** recorded as seen as it opens, from the gate and from Settings (`whats_new_start_test.dart`, `whats_new_settings_row_test.dart`, `whats_new_rule_test.dart`).
- **12** (behaviour): the row's words, a fixes release's whole version, it opens from the first window with `fromSettings` and records it seen, it opens again on each tap, and it hides with no cards (`whats_new_settings_row_test.dart`). The look is the join's goldens.
- **14:** the gate is one place, proved by an earlier show that takes the open (`test/core/after_home/after_home_gate_test.dart`); the preview is off until `main.dart` turns it on (`whats_new_start_test.dart`, and G's seam test).

## Phone steps

For the close's `docs/sprints/whats-new-1-phone-steps.md`:

1. Install the `v1.5.0` build, open it once and sign in. Install the joined build over it and open it: the deck rises once, a beat after Home has arrived. Close it, close the app, open again: nothing.
2. Delete the app, install the joined build, sign in: nothing then, nor on the next open.
3. With the deck due (repeat step 1), open the app from a push: the push's page opens and no deck. Go back to Home: still none. Close the app and open it from its icon: the deck rises.
4. Settings: the What's new row is first in the Help group, reads "See what came in Rounds 1.6.", and opens the deck from its first window. Close it: focus is back on the row.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `flutter analyze`: no issues.
- `python3 scripts/check_all.py`: clean.
- `flutter test test/features/whats_new test/core/after_home test/core/launch test/core/navigation test/features/home test/features/settings`: all 589 passed.
- `flutter test test/board_shots/board_shots_test.dart`: all 364 passed, no golden changed.
- The full suite runs on GitHub CI at the join.
