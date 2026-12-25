# Tour piece 1 · Part A · When it shows

Built Dec 17, 2026 on `tour-1/when-it-shows`, from `docs/sprints/tour-1-plan.md`, Part A, on Part G's head (`03bacd1`). No pull request of its own: it joins with G, B, C, D and E on `tour-1/tour`.

The close folds this note into `docs/sprints/tour-1.md`.

## What was built

- **The memory** (Builds 1, Decided 4). `PrefsTourMemory` (`lib/features/tour/memory/prefs_tour_memory.dart`) keeps G's `TourMemory` in the phone's preferences, one key a person, `tour_offer.<personId>`, holding `due` or `done`; nothing stored is `none`. `markDue` never overwrites what is stored. `main.dart` puts it in place of G's in-memory one.
- **Who is owed it** (Builds 1). `SetupGate.groupEntered` reads the setup status before the new group goes in and calls `owesTourOnFirstGroup` (`memory/tour_due.dart`): owed when that status had no group for this person (or there was none for them at all). Starting a group, joining by code, joining by an invite link and making a crew from a one-off all land through `groupEntered`, so all four count; a second group, or someone the phone already knew in a group, owes nothing. A memory that can't be written is let go: it never stops the join.
- **The rule** (Builds 2), one pure function, `tourOfferDue` (`memory/tour_offer_rule.dart`): turned on, owed, in a group and not inside a one-off, and at least one stop that shows. `stopsThatShow` beside it gives the stops whose `showsWhen` holds, on any phone or on this one (`onlyOn`).
- **The gate's second door** (Builds 3), `lib/core/after_home/`:
  - `AfterHomeGate.settled(context)` opens through `AfterHomeDoor.afterSetup`; `arrived(context)` is the cold start as before. Either takes the open, so it is still one show per open.
  - Home tells it (`home_screen.dart`): on its first arrival after setup it reads the gate as it is built, and once its content first shows it waits `afterSetupWait` (`after_setup_wait.dart`): until the "You're in" toast has risen, stayed its three seconds and slid away, then `duration-base`. With Reduce Motion the toast comes once the crossfade is over, as `ArrivalWelcome` shows it.
  - `PlainStartWatch.plain(door)`: the tabs open and Home on top since the watch began, as before. At a cold start any push or link counts; after setup only one since Home arrived, so an invite link that brought the app up to join still gets the offer.
  - After setup the gate also needs nothing open over Home: neither Home's navigator nor the root one can go back (Done when 5, a sheet). At a cold start the launch covers Home, so that check is left out there.
  - `afterHomeGateProvider` is made fresh for each person who signs in, as `FirstArrival` is.
- **The offer in the gate** (Builds 4). `TourOfferShow` (`lib/features/tour/tour_offer_show.dart`, `order` 10, `tourOfferShowProvider`), one line in `afterHomeShowsProvider` ahead of What's new. It reads the person, their group and one-off when the gate asks, not when it is made, so a change of group never makes a new gate. Shown, it marks the offer done, then calls `TourOfferOpener.open(context, door)`.
- **Take the tour in Settings** (Builds 16, `V2SettingsTour`), in `settings_more_rows.dart`: right under What's new and before Help, with the compass, "Take the tour" and "A quick look around Rounds." (`settingsTourDetail(AppConfig name)`). It shows with or without What's new's cards, and hides inside a one-off. A tap marks the offer done, closes Settings back to its tab's root with the usual back move, waits for Settings to have gone (`ModalRoute.completed`), then calls `TourRunner.start(tabNavigatorContext, from: TourStart.settings)`.
- **Forgotten on sign-out** (Builds 1): `SignOutFlow` forgets the person's memory with the pay links ask. Delete account ends in `SignOutFlow`, so it is forgotten there too; `delete_account_flow.dart` needed no line.
- **Turned on** (Builds 18): `main.dart` sets `tourOfferOnProvider` true and `tourMemoryProvider` to `PrefsTourMemory`. Every test still starts with the offer off.
- **`tourStopsProvider`** in `tour_providers.dart`, giving `tourStops`, so tests can put stops of their own in.

## Decisions made along the way

- **A1** (default): **the after-setup wait is counted, not heard.** The toast host doesn't say when a toast has gone, and it isn't this part's file, so Home counts the toast's own time. A toast touched to pause it, or swiped away early, isn't followed: the door opens on the toast's own time.
- **A2** (default): **after setup, nothing may be open over Home.** The plan's "Home is still on top" reads the router, which doesn't see a sheet or dialog opened on a navigator. The gate also asks that neither navigator can go back, so the offer never lands over a sheet opened in the first few seconds; it waits for the next plain open.
- **A3** (default): **Settings closes back to its own tab's root,** which is Home when it was opened from Home (the usual way). Opened from another tab, it goes to that tab's root and the tour switches to each stop's tab itself (Part B agreed). Going straight to Home would leave Settings waiting in the other tab.
- **A4** (default): **the tour from Settings plays over the tab's navigator,** whose context outlives Settings. Part B's runner reads what it needs from it at the call.
- **A5** (default): **a guest who joins nothing is never owed it**, and someone in a one-off and no group who makes a crew from it is: their status before had no group.
- **A6**: `AfterHomeGate`'s `plainStart` became `plain`, taking the door. Only the gate's own test used it.

## For the join

- **`stopsThatShow`** is the one filter for "a stop that shows". Part B's runner keeps its own (same rule) and its own stops list on its branch; the join can point the runner at `tourStopsProvider` and `stopsThatShow` so there is one filter.
- **Overlap with `bday-1`:** it also edits `after_home_providers.dart` (its envelope show, order 0) and may change `AfterHomeShow.show`. Whichever lands second keeps both lines; the gate's doors are unchanged by it.
- **`settings_appearance_test.dart`** brings Appearance to mid-screen before tapping: with the new row Settings is taller, `ensureVisible` left Light under the top bar and the tap missed. The test checks the same things.

## Look changes

The Take the tour row pushes everything under What's new down one row. These goldens were remade with Flutter 3.50.3 (CI's), light and dark: `MvpSettingsEnd`, `MvpSettingsSignOut`, `MvpSettingsDelete`, `V2SettingsWhatsNew`, and `DarkSettingsEnd`, `DarkSettingsSignOut`, `DarkSettingsDelete`, `DarkV2SettingsWhatsNew`. `MvpSettings` and `MvpSettingsOff` (the top of Settings) didn't change, nor did any other golden. Their screenshots on the canvases are retaken by `/board-shots` on the Mac after the tour ships. `V2SettingsTour`'s own golden comes at the join.

## Done-when checks

- **1** `tour_offer_start_test.dart`: a first group owes it; nothing before the toast has gone and the beat passed; then the offer opens through the after-setup door, once, and is done.
- **2** every way in lands through `groupEntered` (each path's own tests prove it tells the gate); `tour_offer_rule_test.dart` proves `groupEntered`'s rule; a link that brought the app up before the join still gets the offer.
- **3** a second group, a sign-in on a new phone already in a group, an update from a version without it, and signing out and back in (the memory is forgotten, so nothing is owed): nothing. A one-off guest: never in a group, so never due.
- **4** owed from an open that closed early: already there at the next plain cold start, nothing rising; a push or link at a cold start, or before the beat after setup: nothing, still owed; back from the background: nothing.
- **5** the gate opens only with the tabs open (past sign-in, setup, Allow notifications, Update required, No connection), Home on top, and after setup nothing over Home (`after_home_gate_test.dart`).
- **6** with What's new due too, the offer shows and What's new stays due.
- **14** the row's place, words and icon; it closes Settings to Home and plays the tour from Settings once Settings has gone, with the offer done; from another tab it closes to that tab; hidden in a one-off (`tour_settings_row_test.dart`). The look is in the remade goldens.
- The deep dive's "When it shows and when it doesn't" table: each row is a test in `tour_offer_rule_test.dart` or `tour_offer_start_test.dart`, except "a stop's control isn't on screen" (Part B's runner) and "Skip or a crash mid tour" (done the moment the offer appears, so covered by Done when 1).

## Phone steps

For the close: start a first group on a real phone and watch the offer rise a beat after "You're in" has gone; join one by an invite link with the app closed; close the app before the toast has gone and open it again (the offer is already there); open Settings from Home and tap Take the tour.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/tour test/core/after_home test/features/whats_new test/features/settings test/features/home test/core/setup test/core/navigation test/features/join test/features/invite test/features/one_offs test/core/launch`: 1,038 passed, 4 skipped (as on `dev`). `settings_appearance_test.dart`'s one failure on the first run is the miss under the top bar above; it passes since.
- `test/board_shots/board_shots_test.dart`: only the eight Settings goldens above changed.
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
