// The New event sheet (MvpNew; Sprint 7): the "+" on Home and the Events
// tab asks first, Set a date or Poll the group. Set a date opens Create
// event, Poll the group opens Start a poll, each over the tab it came from.
// It rises as every sheet does (Motion 10), and with Reduce Motion fades.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/poll_form/new_event_way_tile.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'poll_form_support.dart';

/// The "+" in the top bar of the tab showing.
Finder get plus => find.descendant(
  of: find.byType(AppTopBar),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppIconButton && widget.icon == AppIcons.plus,
  ),
);

Finder get sheet => find.byType(AppSheetPanel);
Finder get setADate =>
    find.widgetWithText(NewEventWayTile, strings.newEventSheetSetADate);
Finder get pollTheGroup =>
    find.widgetWithText(NewEventWayTile, strings.newEventSheetPoll);

/// Goes to [tab] and taps its "+".
Future<void> openSheet(WidgetTester tester, String tab) async {
  routerOf(tester).go(tab);
  await tester.pumpAndSettle();
  await tester.tap(plus.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('the "+" opens the sheet: New event, its line, and the two '
      'ways side by side, as MvpNew draws them', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openSheet(tester, AppRoutes.home);
    expect(sheet, findsOneWidget);
    expect(find.text(strings.newEventSheetTitle), findsOneWidget);
    expect(find.text(strings.newEventSheetSubtitle), findsOneWidget);
    expect(find.text(strings.newEventSheetSetADateNote), findsOneWidget);
    expect(find.text(strings.newEventSheetPollNote), findsOneWidget);
    final date = tester.getRect(setADate);
    final poll = tester.getRect(pollTheGroup);
    expect(date.top, poll.top, reason: 'one row');
    expect(date.height, poll.height);
    expect(date.right, lessThan(poll.left));
    expect(tester.widget<NewEventWayTile>(setADate).icon, AppIcons.calendar);
    expect(tester.widget<NewEventWayTile>(pollTheGroup).icon, AppIcons.poll);
    // Nothing has opened under it yet.
    expect(locationOf(tester), AppRoutes.home);
    expect(createScreen, findsNothing);
    expect(pollScreen, findsNothing);
  });

  for (final tab in [AppRoutes.home, AppRoutes.events]) {
    testWidgets('Set a date opens Create event over $tab', (tester) async {
      final world = PollWorld();
      await world.pump(tester);
      await openSheet(tester, tab);
      await tester.tap(setADate);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(createScreen, findsOneWidget);
      expect(pollScreen, findsNothing);
      expect(locationOf(tester), tab, reason: 'over the tab');
    });

    testWidgets('Poll the group opens Start a poll over $tab', (tester) async {
      final world = PollWorld();
      await world.pump(tester);
      await openSheet(tester, tab);
      await tester.tap(pollTheGroup);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(pollScreen, findsOneWidget);
      expect(createScreen, findsNothing);
      expect(locationOf(tester), tab, reason: 'over the tab');
      expect(find.byType(AppTabBar).hitTestable(), findsNothing);

      // Cancel goes back to the tab.
      await tester.tap(topBarText(strings.topBarCancel));
      await tester.pumpAndSettle();
      expect(pollScreen, findsNothing);
      expect(locationOf(tester), tab);
    });
  }

  testWidgets('closing the sheet opens nothing: its close button, the scrim '
      'or Android\'s back', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openSheet(tester, AppRoutes.events);
    await tester.tap(
      find.descendant(of: sheet, matching: find.byType(AppIconButton)),
    );
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    await openSheet(tester, AppRoutes.events);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);

    await openSheet(tester, AppRoutes.events);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(createScreen, findsNothing);
    expect(pollScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.events);
  });

  testWidgets('it rises from below over durationBase (Motion 10)', (
    tester,
  ) async {
    final world = PollWorld();
    await world.pump(tester);
    await tester.tap(plus.hitTestable());
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final rising = tester.getRect(sheet).top;
    await tester.pumpAndSettle();
    expect(rising, greaterThan(tester.getRect(sheet).top));
  });

  testWidgets('with Reduce Motion on it doesn\'t move: it fades in, in the '
      'fast crossfade', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = PollWorld();
    await world.pump(tester);
    await tester.tap(plus.hitTestable());
    await tester.pump();
    await tester.pump(MotionPlan.fade.duration ~/ 2);
    final midway = tester.getRect(sheet).top;
    final fading = tester.widget<FadeTransition>(
      find.ancestor(of: sheet, matching: find.byType(FadeTransition)).first,
    );
    expect(fading.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(midway, tester.getRect(sheet).top);
  });

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('the sheet holds on the ${phone.name} at ${scale}x text: '
          'every word whole and both ways reachable', (tester) async {
        final world = PollWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openSheet(tester, AppRoutes.home);
        expect(tester.takeException(), isNull);
        for (final part in [
          find.text(strings.newEventSheetTitle),
          find.text(strings.newEventSheetSubtitle),
          setADate,
          pollTheGroup,
          find.text(strings.newEventSheetSetADateNote),
          find.text(strings.newEventSheetPollNote),
        ]) {
          await expectReachable(tester, part);
        }
        expectNoBrokenWords(tester, within: sheet);
      });
    }
  }
}
