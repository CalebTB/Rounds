// Coming back to the app (Sprint 16.6, Caleb Dec 7): away under
// AppConfig.homeAfter the app is exactly where it was; away that long or
// longer it opens on Home in the same group with any sheet closed; a push
// tap or link that brought it back wins.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/launch/brought_back.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/router_path.dart';
import 'group_switch_test.dart'
    show TwoGroups, openTab, routerOf, tabOf, jordan;

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell)));

/// The app on Crew with a member's page pushed there, and a clock the test
/// moves.
class _Away {
  final world = TwoGroups();
  final clock = FakeClock(testToday);

  Future<void> start(WidgetTester tester) async {
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      lastGroup: world.lastGroup,
      clock: clock,
    );
    await tester.pump(const Duration(seconds: 5));
    await openTab(tester, tabOf(AppRoutes.crew));
    routerOf(tester).go(AppRoutes.crewMember(jordan.id));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
  }

  /// Leaves the app, lets [away] pass on the clock, and comes back.
  Future<void> leaveFor(
    WidgetTester tester,
    Duration away, {
    VoidCallback? whileAway,
  }) async {
    final binding = tester.binding;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    clock.current = clock.current.add(away);
    whileAway?.call();
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(s);
    }
    // Motion 26's cover plays and finishes.
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }
}

void main() {
  const short = [Duration(seconds: 5), Duration(minutes: 10)];
  const long = [Duration(minutes: 30), Duration(hours: 2)];

  for (final away in short) {
    testWidgets('away $away: still on the same page in Crew', (tester) async {
      final a = _Away();
      await a.start(tester);
      await a.leaveFor(tester, away);
      expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
      expect(_container(tester).read(currentGroupIdProvider), a.world.usuals);
    });
  }

  for (final away in long) {
    testWidgets('away $away: opens on Home in the same group, Crew at its '
        'root', (tester) async {
      final a = _Away();
      await a.start(tester);
      await a.leaveFor(tester, away);
      expect(routerPath(tester), AppRoutes.home);
      expect(_container(tester).read(currentGroupIdProvider), a.world.usuals);
      await openTab(tester, tabOf(AppRoutes.crew));
      expect(routerPath(tester), AppRoutes.crew);
    });
  }

  Future<void> openSheet(WidgetTester tester) async {
    showAppSheet<void>(
      context: tester.element(find.byType(AppShell)),
      title: 'A sheet',
      builder: (_) => const Text('Sheet body'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsOneWidget);
  }

  testWidgets('an open sheet closes after 30 minutes away', (tester) async {
    final a = _Away();
    await a.start(tester);
    await openSheet(tester);
    await a.leaveFor(tester, AppConfig.homeAfter);
    expect(find.text('Sheet body'), findsNothing);
    expect(routerPath(tester), AppRoutes.home);
  });

  testWidgets('an open sheet stays open under 30 minutes', (tester) async {
    final a = _Away();
    await a.start(tester);
    await openSheet(tester);
    await a.leaveFor(tester, const Duration(minutes: 10));
    expect(find.text('Sheet body'), findsOneWidget);
    expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
  });

  testWidgets('a push tap while away wins: no reset to Home', (tester) async {
    final a = _Away();
    await a.start(tester);
    await a.leaveFor(
      tester,
      const Duration(hours: 2),
      whileAway: () => _container(tester).read(broughtBackProvider).mark(),
    );
    expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
  });

  testWidgets('exactly homeAfter is long; one second under is not', (
    tester,
  ) async {
    final a = _Away();
    await a.start(tester);
    await a.leaveFor(tester, AppConfig.homeAfter - const Duration(seconds: 1));
    expect(routerPath(tester), AppRoutes.crewMember(jordan.id));
    await a.leaveFor(tester, AppConfig.homeAfter);
    expect(routerPath(tester), AppRoutes.home);
  });
}
