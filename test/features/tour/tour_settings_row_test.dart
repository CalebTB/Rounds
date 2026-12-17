import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/settings/settings_screen.dart';
import 'package:rounds/features/tour/tour_memory.dart';
import 'package:rounds/features/tour/tour_runner.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/router_path.dart';
import '../one_offs/one_off_world.dart' as one_offs;
import '../settings/settings_test_kit.dart';
import '../whats_new/whats_new_test_kit.dart';
import 'tour_when_kit.dart';

/// Settings' Take the tour row (tour-1, Builds 16; Done when 14, its
/// behaviour; its look is in the Settings goldens), and the memory
/// forgotten on sign-out (Builds 1).
void main() {
  late MemoryTourMemory memory;
  late FakeTourRunner runner;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    memory = MemoryTourMemory();
    runner = FakeTourRunner();
  });

  List<Override> tour() => tourOn(
    memory: memory,
    opener: FakeTourOfferOpener(),
    runner: runner,
    on: false,
  );

  /// Jordan on the tabs, with What's new's cards for this build.
  Future<void> pumpJordan(WidgetTester tester) => pumpApp(
    tester,
    auth: FakeAuth.signedInAs(jordan),
    overrides: [
      ...tour(),
      whatsNewReleaseProvider.overrideWithValue(sampleRelease()),
    ],
  );

  Finder row() =>
      onSettings(find.widgetWithText(AppListRow, strings.settingsTour));

  testWidgets('Done when 14: the row sits right under What\'s new, with '
      'the compass and its line, before Help', (tester) async {
    await pumpJordan(tester);
    await openSettings(tester);
    await tester.ensureVisible(row());
    await tester.pumpAndSettle();
    expect(row(), findsOneWidget);
    expect(
      onSettings(find.text(strings.settingsTourDetail(AppConfig.appName))),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row(),
        matching: find.byWidgetPredicate(
          (widget) => widget is AppRowIcon && widget.icon == AppIcons.compass,
        ),
      ),
      findsOneWidget,
    );
    final whatsNew = onSettings(
      find.widgetWithText(AppListRow, strings.settingsWhatsNew),
    );
    final help = onSettings(
      find.widgetWithText(AppListRow, strings.settingsHelp),
    );
    expect(
      tester.getTopLeft(row()).dy,
      greaterThan(tester.getTopLeft(whatsNew).dy),
    );
    expect(
      tester.getTopLeft(help).dy,
      greaterThan(tester.getTopLeft(row()).dy),
    );
  });

  testWidgets('it shows with no What\'s new cards too', (tester) async {
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(jordan),
      overrides: [...tour(), whatsNewReleaseProvider.overrideWithValue(null)],
    );
    await openSettings(tester);
    await tester.ensureVisible(row());
    expect(row(), findsOneWidget);
  });

  testWidgets('Done when 14: it closes Settings back to Home, then plays '
      'the tour from Settings, with no offer, and the offer is done', (
    tester,
  ) async {
    await pumpJordan(tester);
    await memory.markDue(jordan.id);
    await openSettings(tester);
    await tester.ensureVisible(row());
    await tester.pumpAndSettle();
    await tester.tap(row());
    await tester.pump();
    expect(runner.starts, isEmpty, reason: 'not until Settings has gone');

    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(routerPath(tester), AppRoutes.home);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(runner.starts, [TourStart.settings]);
    expect(runner.mounted, [isTrue]);
    expect(await memory.state(jordan.id), TourOfferState.done);
  });

  testWidgets('opened from another tab, it closes back to that tab\'s '
      'root, and the tour takes it from there', (tester) async {
    await pumpJordan(tester);
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    await openSettings(tester, tabRoot: AppRoutes.events);
    await tapAndSettle(tester, row());
    expect(find.byType(SettingsScreen), findsNothing);
    expect(routerPath(tester), AppRoutes.events);
    expect(runner.starts, [TourStart.settings]);
    expect(runner.mounted, [isTrue]);
  });

  testWidgets('Done when 14: hidden inside a one-off', (tester) async {
    final world = one_offs.OneOffWorld();
    await world.pump(tester, overrides: tour());
    await one_offs.pickInMenu(tester, 'Maya’s housewarming');
    await openSettings(tester, tabRoot: AppRoutes.oneOffEvent);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(row(), findsNothing);
  });

  testWidgets('signing out forgets where the offer stood for that person '
      'only', (tester) async {
    await pumpJordan(tester);
    await memory.markDone(jordan.id);
    await memory.markDue(sam.id);
    await openSettings(tester);
    await tapAndSettle(tester, actionRow(strings.settingsSignOut));
    await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));
    expect(await memory.state(jordan.id), TourOfferState.none);
    expect(await memory.state(sam.id), TourOfferState.due);
  });
}
