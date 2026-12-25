# Tour piece 1 · Part G · Groundwork

Built Dec 17, 2026 on `tour-1/groundwork`, from `docs/sprints/tour-1-plan.md`, Part G. No pull request of its own: Parts A to E build on its pushed head, and the join (`tour-1/tour`) opens the one pull request "Tour 1 · The tour" into `dev`.

The close folds this note into `docs/sprints/tour-1.md`.

## What was built

Nothing changes on screen. No existing golden changes.

- **The approved plan,** committed unchanged as `docs/sprints/tour-1-plan.md`.
- **The "Design:" commit.** The twelve boards and their dark twins (`V2TourOffer`, `V2TourStopGroups`, `V2TourStopBell`, `V2TourStop`, `V2TourStopLow`, `V2TourStopEvents`, `V2TourStopTab`, `V2TourStopCrewChat`, `V2TourStopCircles`, `V2TourStopLast`, `V2TourLarge`, `V2SettingsTour`) and Motions 47 (`MotionTourOffer`) and 48 (`MotionTourStops`), copied unchanged from the canvas Rounds · Onboarding tour at version `1797466027-0465`, the version the plan names (still live on Dec 17). `design/INDEX.md` and `design/index.json` list them under "Tour piece 1 · A first look around" (piece `tour-1`). The `Tip` component from Appendix A (`design/system/components/Tip/README.md` and a `preview.html` drawn from `V2TourStop`'s tip), and Appendix B's lines in `design/system/components/Window/README.md`. The canvas's copies of Motions 9 and 23 are not copied: they are in `design/` already.
- **`docs/SOURCES.md`** lists the canvas after What's new.
- **The gate's door.** `AfterHomeDoor { coldStart, afterSetup }` and `AfterHomeShow.show(context, door)` in `lib/core/after_home/after_home_show.dart`. The gate passes `coldStart`, its only door until Part A adds the second. `WhatsNewShow.show` takes the door: a cold start is as today, and after setup the deck would rise.
- **The stubs** in `lib/features/tour/`, each compiling and doing nothing yet (table below), and `TourAnchor`, complete.
- **The amounts** (`TourAmounts`, `lib/core/theme/tour_amounts.dart`, exported from `theme.dart`): the spot's room (`space-1`), the ring (2) and its halo (6), the tip's inset (`space-4`), the gap from the spot to the tip (18), and the pointer (`space-4` square turned 45°, 7 out, corners 3). The tip's dots are What's new's (`WhatsNewAmounts.dot`, `dotGap`, `dotCurrentWidth`).
- **The shared icon `AppIcons.compass`** (`assets/icons/compass.svg`), drawn by both the offer's overline (C) and the Settings row (A).
- **The frame's strings,** so no two parts add the same key: `tourOfferOverline(appName)`, `tourOfferTitle`, `tourOfferHeading`, `tourOfferLine(group)`, `tourOfferShowMe`, `tourOfferNotNow`, `tourSkip`, `tourNext`, `tourDone`, `tourTipOf(n, count)`, `settingsTour`, `settingsTourDetail(appName)`.

## What was left out, and why

Everything on screen: the parts build it.

## Schema changes

None.

## Decisions made along the way

- **G1** (default, waiting on Caleb): **`WhatsNewOpener.open` gains `rise`,** so the What's new show can rise through the after-setup door without being "from Settings" (which also moves focus back to the row). Plan step 4 asks that What's new would rise after setup; the opener had no other way to say it. Defaults to false, so every caller is as before. The test kit's fake opener records it.
- **G2** (default): **a stop's tab is its tab's path** (`AppRoutes.home`, `AppRoutes.events`, `AppRoutes.crew`, `AppRoutes.money`), the same value `appTabs` holds as `path:`. The top bar stops sit on Home.
- **G3** (default): **`showsWhen` takes a `TourRead`,** a provider reader (`T Function<T>(ProviderListenable<T>)`), so the runner can pass a `ProviderContainer`'s or a `WidgetRef`'s `read` and tests a fake.
- **G4** (default): **the limits** are `TourLimits.stops` (9), `.title` (30) and `.line` (90). `overLimits(stops, strings)` lists every way a list breaks them, in words, and is empty for a good list; the list's test and the runner assert it is empty. A `const` list can't assert its own length, so nothing is asserted when the list is made.
- **G5** (default): **`TourAnchors` holds every built place of an anchor** and `find(id)` gives the one on show: mounted, laid out, and in a subtree whose `TickerMode` is on (so not a tab kept alive behind another). `placeOf(id)` gives its global rectangle. One registry for the app, `tourAnchorsProvider`, in `tour_anchor.dart`.
- **G6** (default): **`TourMemory` is asynchronous** (`Future`s), since the phone's preferences are. `TourOfferState` is `none`, `due` or `done`; `markDue` never overwrites what is stored. `MemoryTourMemory` keeps it in memory, and is what `tourMemoryProvider` gives until `main.dart` puts A's preferences memory in its place.
- **G7** (default): **the offer's overline names the app** (`tourOfferOverline(appName)`, "New to Rounds", shown in upper case), since the app name comes from the app config. The X beside the title reads `tourOfferNotNow`, as the board's label does.

## Names added or changed

No tables or server functions, so `docs/names.json` doesn't change.

## For the other parts

Build on the head of `tour-1/groundwork`, the commit that adds this note.

| Name | File | Owner after G |
| --- | --- | --- |
| `AfterHomeDoor`, `AfterHomeShow.show(context, door)` | `lib/core/after_home/after_home_show.dart` | A |
| `AfterHomeGate` (passes `coldStart`) | `lib/core/after_home/after_home_gate.dart` | A |
| `TourStop` (`id`, `feature`, `tab`, `anchor`, `title`, `line`, `showsWhen`, `since`, `onlyOn`), `TourRead`, `TourLimits`, `overLimits(stops, strings)` | `lib/features/tour/tour_stop.dart` | G (say so in your note if you need a change) |
| `TourAnchorId` (the nine), `TourAnchor(id, child)`, `TourAnchors.find`, `.placeOf`, `tourAnchorsProvider` | `lib/features/tour/tour_anchor.dart` | G (B reads it, D wraps with it) |
| `tourStops` | `lib/features/tour/tour_stops.dart` | D |
| `TourMemory` (`state`, `markDue`, `markDone`, `forget`), `TourOfferState`, `MemoryTourMemory` | `lib/features/tour/tour_memory.dart` | A |
| `TourRunner.start(context, {from})`, `TourStart { offer, settings }` | `lib/features/tour/tour_runner.dart` | B |
| `TourOfferOpener.open(context, door)`, completing true on Show me | `lib/features/tour/tour_offer.dart` | C |
| `tourOfferOnProvider`, `tourMemoryProvider`, `tourRunnerProvider`, `tourOfferOpenerProvider` | `lib/features/tour/tour_providers.dart` | A (B and C read their own) |
| `TourAmounts` | `lib/core/theme/tour_amounts.dart` | G (B may add amounts the tip needs; say so in its note) |
| `AppIcons.compass` | `lib/core/widgets/icons/app_icons.dart` | G |

Notes for each part:

- **A.** The gate's show is `TourOfferShow`, `order` 10, one line in `afterHomeShowsProvider`. Its `show(context, door)` marks the memory done, then calls `ref.read(tourOfferOpenerProvider).open(context, door)`. The Settings row calls `ref.read(tourRunnerProvider).start(context, from: TourStart.settings)` after closing Settings, and marks done. **Overlap:** the approved `bday-1` plan also edits `after_home_providers.dart` (its envelope show, order 0) and may change `AfterHomeShow.show`; whichever lands second keeps both.
- **B.** `TourRunner.start` reads `tourStops`, keeps the ones whose `showsWhen(container.read)` is true and whose `onlyOn` is null or the phone's, asserts `overLimits` is empty, then finds each control with `ref.read(tourAnchorsProvider).find(stop.anchor)`. The dots read `tourTipOf(n, count)`; Skip, Next and Done are `tourSkip`, `tourNext`, `tourDone`.
- **C.** The offer: overline `tourOfferOverline(AppConfig name)` with `AppIcons.compass`, title `tourOfferTitle`, heading `tourOfferHeading`, line `tourOfferLine(group name)`, buttons `tourOfferShowMe` and `tourOfferNotNow`. `rise` is `door == AfterHomeDoor.afterSetup`. On Show me, after the window has gone, call `ref.read(tourRunnerProvider).start(context, from: TourStart.offer)`.
- **D.** Entries look like `TourStop(id: 'bell', feature: 'Notifications', tab: AppRoutes.home, anchor: TourAnchorId.bell, title: (s) => s.tourStopBellTitle, line: (s) => s.tourStopBellLine, showsWhen: (_) => true, since: '1.6.0')`, so E's check can read them. Wrap each control once with `TourAnchor(id: TourAnchorId.x, child: ...)`.
- **E.** The check can read the anchors from `enum TourAnchorId` in `tour_anchor.dart`, the entries' `anchor: TourAnchorId.x`, `tab: AppRoutes.x` and `(s) => s.key` from `tour_stops.dart`, and the limits from `TourLimits` in `tour_stop.dart`. The list is empty on G.
- **Strings.** Everyone adds to the end of `lib/l10n/app_en.arb`; the join keeps both sides. After `flutter gen-l10n`, check the generated header still has the `flutter_localizations` import and the three delegates.

## Known bugs and rough edges

None. Nothing is drawn yet.

## Done-when checks

- **Done when 17, shape only:** passed here. `test/features/tour/tour_seams_test.dart` covers the limits and `overLimits`, the empty list, `TourAnchor` (draws nothing, says where its control is, forgets it once gone, finds the one on show), the in-memory memory, the providers (the offer off until told), the door, the nine anchors, the frame's strings and the compass. `test/core/after_home/after_home_gate_test.dart` checks the gate tells a show the cold start opened it, and `whats_new_start_test.dart` that What's new doesn't rise at a cold start. No existing golden changed (`board_shots_test.dart` passed whole).

## Phone steps

None. Nothing changes on screen.

## Checks

On this branch, with Flutter 3.50.3 (CI's):

- `python3 scripts/check_all.py`: clean.
- `flutter analyze`: no issues.
- `flutter test test/features/tour test/core/after_home test/features/whats_new test/features/settings test/features/home test/core/widgets/app_icon_test.dart test/board_shots/board_shots_test.dart`: all passed.
- No pull request, so no CI here; the join's pull request runs the full suite on GitHub.
