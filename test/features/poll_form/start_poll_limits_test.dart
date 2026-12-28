// limits-1, Part C: Find a date at its most days and past five
// (V2DaysFull, V2DaysTen, V2DaysTenLarge; Motion 75 · Up to 10 days).
// Builds 4 and 5, Done when 2, 4 and 5, on fakes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/config/poll_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/poll_form/add_day_tile.dart';
import 'package:rounds/features/poll_form/offered_day_arrives.dart';
import 'package:rounds/features/poll_form/offered_day_tile.dart';

import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/real_font.dart';
import 'poll_form_support.dart';

/// Offers the first [count] days from Saturday, Nov 28 on, but for the
/// first [after], which are offered already: three in November, the rest
/// in December, where the picker opens next.
Future<void> offerDays(WidgetTester tester, int count, {int after = 0}) async {
  final days = [28, 29, 30, 1, 2, 3, 4, 5, 6, 7];
  for (final day in days.take(count).skip(after)) {
    await addDayOnAndroid(tester, day);
  }
}

/// A world whose group has Rounds+, as the server and the group's limits
/// both say.
PollWorld plusWorld() {
  final world = PollWorld();
  world.groupLimits.limits = fakePlusGroupLimits;
  world.polls.limits = const PollLimits(minDays: 2, maxDays: 10);
  return world;
}

/// The top of each offered day's tile, in order.
List<double> dayTops(WidgetTester tester) => [
  for (final tile in dayTiles.evaluate())
    tester.getTopLeft(find.byWidget(tile.widget)).dy,
];

void main() {
  setUpAll(loadRoboto);

  testWidgets('a free group at five days: Add just goes, and nothing says '
      'Rounds+ (V2DaysFull)', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await offerDays(tester, 5);

    expect(dayTiles, findsNWidgets(5));
    expect(addTile, findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Rounds\\+')), findsNothing);
    // One row, as today.
    expect(dayTops(tester).toSet(), hasLength(1));
    expect(world.groupLimits.reads, contains(world.form.groupId));
  });

  testWidgets('with Rounds+ a poll takes ten days: Add stays past five and '
      'goes at ten, and the ten wrap five to a row (V2DaysTen)', (
    tester,
  ) async {
    final world = plusWorld();
    await world.pump(tester);
    await openPoll(tester);
    expect(find.text(strings.pollFormHint(2, 10)), findsOneWidget);

    await offerDays(tester, 5);
    expect(addTile, findsOneWidget);
    // The Add tile starts the second row.
    expect(tester.getTopLeft(addTile).dy, greaterThan(dayTops(tester).last));

    await offerDays(tester, 10, after: 5);
    expect(dayTiles, findsNWidgets(10));
    expect(addTile, findsNothing);
    final tops = dayTops(tester);
    expect(tops.sublist(0, 5).toSet(), hasLength(1));
    expect(tops.sublist(5).toSet(), hasLength(1));
    expect(tops[5], greaterThan(tops[0]));
    // The second row starts under the first.
    expect(
      tester.getTopLeft(dayTiles.at(5)).dx,
      tester.getTopLeft(dayTiles.at(0)).dx,
    );
  });

  testWidgets('Send poll sends all ten days', (tester) async {
    final world = plusWorld();
    await world.pump(tester);
    await openPoll(tester);
    await type(tester, nameField, 'Cabin weekend');
    await offerDays(tester, 10);
    final hold = world.polls.hold = Completer<void>();
    await tapShown(tester, mainButton);

    expect(world.polls.created.single.draft.days, [
      const CalendarDay(2026, 11, 28),
      const CalendarDay(2026, 11, 29),
      const CalendarDay(2026, 11, 30),
      for (var day = 1; day <= 7; day++) CalendarDay(2026, 12, day),
    ]);
    world.polls
      ..createFailure = const EventsFailure(EventsProblem.unreachable)
      ..hold = null;
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('the most days rise when the group gets Rounds+ and go back '
      'when it ends, with the form open', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await type(tester, nameField, 'Cabin weekend');
    await offerDays(tester, 5);
    expect(addTile, findsNothing);
    expect(mainButtonEnabled(tester), isTrue);

    world.groupLimits.change(world.form.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(addTile, findsOneWidget);
    expect(dayTiles, findsNWidgets(5));
    expect(find.text('Cabin weekend'), findsOneWidget);

    await addDayOnAndroid(tester, 3);
    expect(dayTiles, findsNWidgets(6));

    // It ends: every day offered stays, Add goes, and the poll can't be
    // sent until it is back to five.
    world.groupLimits.change(world.form.groupId, fakeFreeGroupLimits);
    await tester.pumpAndSettle();
    expect(dayTiles, findsNWidgets(6));
    expect(addTile, findsNothing);
    expect(mainButtonEnabled(tester), isFalse);
    expect(find.text(strings.pollFormHint(2, 5)), findsOneWidget);
    expect(find.textContaining('Rounds+'), findsNothing);

    await tapShown(
      tester,
      removeBadge(
        strings.pollFormDay(const CalendarDay(2026, 12, 3).toDateTime()),
      ),
    );
    expect(dayTiles, findsNWidgets(5));
    expect(mainButtonEnabled(tester), isTrue);
  });

  testWidgets('a new day pops into its place without its words changing '
      'size, and the card grows for the second row', (tester) async {
    final world = plusWorld();
    await world.pump(tester);
    await openPoll(tester);
    await offerDays(tester, 4);
    final card = find.ancestor(
      of: dayTiles.first,
      matching: find.byType(AnimatedSize),
    );
    final oneRow = tester.getSize(card).height;

    // The fifth day: Add wraps to a second row, and the card grows.
    await tapShown(tester, addTile);
    await tester.tap(inPicker(find.text('2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(materialOk(tester)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(AppDurations.durationFast ~/ 2);

    final fresh = find.ancestor(
      of: dayTiles.last,
      matching: find.byType(OfferedDayArrives),
    );
    final fade = tester.widget<Opacity>(
      find.descendant(of: fresh, matching: find.byType(Opacity)).first,
    );
    expect(fade.opacity, inExclusiveRange(0, 1));
    // It opens from its middle: clipped, never scaled.
    for (final scales in [Transform, ScaleTransition]) {
      expect(
        find.descendant(
          of: fresh,
          matching: find.ancestor(
            of: dayTiles.last,
            matching: find.byType(scales),
          ),
        ),
        findsNothing,
      );
    }
    final partWay = tester.getSize(card).height;
    expect(partWay, greaterThan(oneRow));

    await tester.pumpAndSettle();
    expect(tester.getSize(card).height, greaterThan(partWay));
    expect(
      tester
          .widget<Opacity>(
            find.descendant(of: fresh, matching: find.byType(Opacity)).first,
          )
          .opacity,
      1,
    );
  });

  testWidgets('with Reduce Motion on the card has its new size at once and '
      'the new day fades in', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = plusWorld();
    await world.pump(tester);
    await openPoll(tester);
    await offerDays(tester, 4);
    final card = find.ancestor(
      of: dayTiles.first,
      matching: find.byType(AnimatedSize),
    );
    final oneRow = tester.getSize(card).height;

    await tapShown(tester, addTile);
    await tester.tap(inPicker(find.text('2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(materialOk(tester)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final twoRows = tester.getSize(card).height;
    expect(twoRows, greaterThan(oneRow));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.getSize(card).height, twoRows);
    expect(dayTiles, findsNWidgets(5));
  });

  for (final phone in [smallestPhone, everydayPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('ten days hold on ${phone.name} at text $scale', (
        tester,
      ) async {
        final world = plusWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openPoll(tester);
        await offerDays(tester, 10);
        expect(tester.takeException(), isNull);
        expect(dayTiles, findsNWidgets(10));
        // Every day is inside the card, whole.
        final card = tester.getRect(
          find.ancestor(
            of: dayTiles.first,
            matching: find.byType(AnimatedSize),
          ),
        );
        for (final tile in dayTiles.evaluate()) {
          final rect = tester.getRect(find.byWidget(tile.widget));
          expect(rect.left, greaterThanOrEqualTo(card.left));
          expect(rect.right, lessThanOrEqualTo(card.right));
        }
        expect(find.byType(AddDayTile), findsNothing);
        expect(find.byType(OfferedDayTile), findsNWidgets(10));
      });
    }
  }
}
