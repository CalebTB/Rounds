// The date and time wheels hold on the smallest and the largest phone at
// 1x, 2x and about 3.1x text (decision 28). Their text stops growing at
// ComponentAmounts.wheelTextScaleMax, so three columns sit side by side
// even at the largest text, "September" included (decision 31); the bar's
// Done still grows, and stays clear of the status bar.
import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/wheels/date_wheel.dart';
import 'package:rounds/core/widgets/wheels/time_wheel.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../../support/wheels.dart';
import '../harness.dart' show pumpComponent;

late BuildContext page;

Future<void> pumpPage(
  WidgetTester tester,
  Phone phone,
  double scale, {
  bool bold = false,
}) => pumpComponent(
  tester,
  Builder(
    builder: (context) {
      page = context;
      return const SizedBox.shrink();
    },
  ),
  width: phone.size.width,
  height: phone.size.height,
  safeArea: phone.safeArea,
  textScale: scale,
  boldText: bold,
);

/// The open wheel holds on [phone]: Done in reach below the status bar,
/// every column on screen at its full size, the row each picked shown
/// whole in the wheel's capped text, and no word broken.
Future<void> expectWheelHolds(
  WidgetTester tester,
  Phone phone,
  double scale, {
  required Map<String, String> picked,
}) async {
  expect(tester.takeException(), isNull);
  final done = find.text(strings.monthPickerDone);
  await expectReachable(tester, done);
  expect(tester.getTopLeft(done).dy, greaterThanOrEqualTo(phone.safeArea.top));
  final shownScale = math.min(scale, ComponentAmounts.wheelTextScaleMax);
  for (final MapEntry(key: column, value: row) in picked.entries) {
    final rect = tester.getRect(wheelColumn(column));
    expect(rect.left, greaterThanOrEqualTo(0), reason: column);
    expect(rect.right, lessThanOrEqualTo(phone.size.width), reason: column);
    expect(rect.bottom, lessThanOrEqualTo(phone.size.height), reason: column);
    final words = find.descendant(
      of: wheelIn(column),
      matching: find.text(row),
    );
    expect(words.hitTestable(), findsOneWidget, reason: '$column: $row');
    // Drawn at its full size: the columns didn't have to shrink to fit.
    final drawn = tester.getRect(words);
    final laidOut = tester.getSize(words);
    expect(drawn.width, moreOrLessEquals(laidOut.width), reason: column);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: words, matching: find.byType(RichText)),
    );
    expect(
      paragraph.textScaler.scale(AppTextStyles.body.fontSize!),
      moreOrLessEquals(AppTextStyles.body.fontSize! * shownScale),
      reason: '$column grows to the cap and no further',
    );
    final extent = tester.widget<CupertinoPicker>(wheelIn(column)).itemExtent;
    expect(extent, moreOrLessEquals(AppSizes.tapMin * shownScale));
  }
  expectNoBrokenWords(tester);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the date wheel holds, the longest month showing, $where', (
        tester,
      ) async {
        await pumpPage(tester, phone, scale);
        unawaited(
          showBirthdayWheel(
            page,
            month: 9,
            day: 30,
            year: 2026,
            firstYear: 1900,
            lastYear: 2026,
            onChanged: (_) {},
          ),
        );
        await tester.pumpAndSettle();
        await expectWheelHolds(
          tester,
          phone,
          scale,
          picked: {
            strings.wheelMonthLabel: 'September',
            strings.wheelDayLabel: '30',
            strings.wheelYearLabel: '2026',
          },
        );
      });

      testWidgets('the time wheel holds $where', (tester) async {
        await pumpPage(tester, phone, scale);
        unawaited(
          showTimeWheel(
            page,
            time: const TimeOfDay(hour: 22, minute: 45),
            onChanged: (_) {},
          ),
        );
        await tester.pumpAndSettle();
        await expectWheelHolds(
          tester,
          phone,
          scale,
          picked: {
            strings.wheelHourLabel: '10',
            strings.wheelMinuteLabel: '45',
            strings.wheelPeriodLabel: 'PM',
          },
        );
      });
    }
  }

  testWidgets('with Bold Text on the smallest phone at about 3.1x, the '
      'date wheel\'s three columns still fit', (tester) async {
    await pumpPage(tester, smallestPhone, largestTextScale, bold: true);
    unawaited(
      showBirthdayWheel(
        page,
        month: 9,
        day: 30,
        year: 2026,
        firstYear: 1900,
        lastYear: 2026,
        onChanged: (_) {},
      ),
    );
    await tester.pumpAndSettle();
    await expectWheelHolds(
      tester,
      smallestPhone,
      largestTextScale,
      picked: {
        strings.wheelMonthLabel: 'September',
        strings.wheelDayLabel: '30',
        strings.wheelYearLabel: '2026',
      },
    );
  });
}
