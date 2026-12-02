// Home's See all switches to the Events tab the way the tab bar does
// (Motion 9; Sprint 9's phone finding 7): through the shell's own tab
// switch, so the screen crossfades and the Events icon bounces frame for
// frame as a tap on Events does, and it lands on Upcoming's list even when
// an event page a card opened was left on top of Events.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tab_bar/tab_bar_tab.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/events_view.dart';

import '../../features/events/events_support.dart';
import '../../features/home/home_coming_up_test.dart' show homeWorld;
import '../../features/home/home_support.dart' show onHome;
import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/router_path.dart';

/// The Events tab's icon's scale in the tab bar now.
double eventsIconScale(WidgetTester tester) {
  final tab = find.ancestor(
    of: find.descendant(
      of: find.byType(AppTabBar),
      matching: find.text(strings.tabEvents),
    ),
    matching: find.byType(TabBarTab),
  );
  final scale = find.descendant(
    of: tab,
    matching: find.byType(ScaleTransition),
  );
  return tester.widget<ScaleTransition>(scale.first).scale.value;
}

/// What the switch looks like frame by frame, from now until it settles:
/// Events' heading's painted opacity, Home's Coming up's, and the Events
/// icon's scale, each to two places.
Future<List<String>> framesOfSwitch(WidgetTester tester) async {
  final frames = <String>[];
  final frame = AppDurations.durationFast ~/ 12;
  for (var i = 0; frame * i <= AppDurations.durationBase; i++) {
    await tester.pump(frame);
    final events = topBarText(strings.tabEvents);
    frames.add(
      [
        if (events.evaluate().isEmpty)
          '-'
        else
          paintedOpacity(tester, events.first),
        paintedOpacity(tester, find.text(strings.homeComingUp)),
        eventsIconScale(tester),
      ].map((v) => v is double ? v.toStringAsFixed(2) : '$v').join('/'),
    );
  }
  await tester.pumpAndSettle();
  return frames;
}

/// The frames of a switch to Events from Home, by See all or by the tab
/// bar, after [before] has run on the Events tab.
Future<List<String>> switchToEvents(
  WidgetTester tester, {
  required bool bySeeAll,
  Future<void> Function()? before,
}) async {
  await homeWorld().openEvents(tester);
  await before?.call();
  await tester.tap(tabBarLabel(strings.tabHome));
  await tester.pumpAndSettle();
  await tester.tap(
    bySeeAll ? onHome(strings.homeSeeAll) : tabBarLabel(strings.tabEvents),
  );
  return framesOfSwitch(tester);
}

void main() {
  testWidgets('See all runs the same crossfade and bounce as tapping Events '
      'in the tab bar', (tester) async {
    final byTab = await switchToEvents(tester, bySeeAll: false);
    // The switch moves: Events fades in and Home out.
    expect(byTab.first, isNot(byTab.last));
    expect(byTab.last, startsWith('1.00/0.00/1.00'));

    await tester.pumpWidget(const SizedBox());
    final bySeeAll = await switchToEvents(tester, bySeeAll: true);
    expect(bySeeAll, byTab);
  });

  testWidgets('See all runs the same crossfade the first time Events opens', (
    tester,
  ) async {
    Future<List<String>> firstSwitch({required bool bySeeAll}) async {
      await homeWorld().pump(tester);
      await tester.tap(
        bySeeAll ? onHome(strings.homeSeeAll) : tabBarLabel(strings.tabEvents),
      );
      return framesOfSwitch(tester);
    }

    final byTab = await firstSwitch(bySeeAll: false);
    await tester.pumpWidget(const SizedBox());
    expect(await firstSwitch(bySeeAll: true), byTab);
  });

  testWidgets('See all lands on Upcoming\'s list even when an event page a '
      'card opened was left on top of Events', (tester) async {
    await switchToEvents(
      tester,
      bySeeAll: true,
      before: () async {
        await tester.tap(onEvents('Holiday party'));
        await tester.pumpAndSettle();
        expect(find.byType(EventScreen).hitTestable(), findsOneWidget);
      },
    );

    expect(routerPath(tester), AppRoutes.events);
    expect(find.byType(EventScreen), findsNothing);
    expect(onEvents('Secret Santa swap').hitTestable(), findsOneWidget);
    expect(
      tester
          .widget<AppViewSwitch<EventsView>>(
            find.byType(AppViewSwitch<EventsView>),
          )
          .picked,
      EventsView.upcoming,
    );
  });

  testWidgets('See all from Past lands on Upcoming, crossfading', (
    tester,
  ) async {
    final frames = await switchToEvents(
      tester,
      bySeeAll: true,
      before: () async {
        await tester.tap(
          find.descendant(
            of: find.byType(AppViewSwitch<EventsView>),
            matching: find.text(strings.eventsViewPast),
          ),
        );
        await tester.pumpAndSettle();
      },
    );
    expect(frames.first, isNot(frames.last));
    expect(onEvents('Secret Santa swap').hitTestable(), findsOneWidget);
  });
}
