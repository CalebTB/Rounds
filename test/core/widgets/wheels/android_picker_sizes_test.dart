// Android's own date and time pickers for an event hold on the small, the
// everyday and the large phone at 1x, 2x and about 3.1x text, with Bold
// Text off and on: the time picker's text stops growing at the wheels' cap
// (Sprint 2, decision 17), the date picker's at its own lower one (decision
// 21), so no word breaks, nothing overflows, and OK and Cancel stay in
// reach. The calendar's longest month, "December 2026", shows in every
// case.
import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/wheels/event_pickers.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../harness.dart' show pumpComponent;

late BuildContext page;

Future<void> pumpPage(
  WidgetTester tester,
  Phone phone,
  double scale,
  bool bold,
) => pumpComponent(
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
  platform: TargetPlatform.android,
);

/// The open picker holds: no overflow, no broken word, its text grown no
/// further than [cap], and OK and Cancel on screen to tap.
Future<void> expectPickerHolds(
  WidgetTester tester,
  double scale, {
  required double cap,
}) async {
  expect(tester.takeException(), isNull);
  final strings = MaterialLocalizations.of(page);
  for (final button in [strings.okButtonLabel, strings.cancelButtonLabel]) {
    await expectReachable(tester, find.text(button));
  }
  final ok = tester.renderObject<RenderParagraph>(
    find.descendant(
      of: find.text(strings.okButtonLabel),
      matching: find.byType(RichText),
    ),
  );
  expect(
    ok.textScaler.scale(1),
    moreOrLessEquals(scale < cap ? scale : cap),
    reason: 'grows to its cap and no further',
  );
  expectNoBrokenWords(tester);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        final where =
            'on the ${phone.name} at ${scale}x text'
            '${bold ? ', with Bold Text' : ''}';

        testWidgets('the date picker holds $where', (tester) async {
          await pumpPage(tester, phone, scale, bold);
          unawaited(
            pickEventDay(
              page,
              day: DateTime(2026, 12, 30),
              today: testToday,
              onChanged: (_) {},
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(DatePickerDialog), findsOneWidget);
          await expectReachable(tester, find.text('December 2026'));
          await expectPickerHolds(
            tester,
            scale,
            cap: ComponentAmounts.androidDatePickerTextScaleMax,
          );
        });

        testWidgets('the time picker holds $where', (tester) async {
          await pumpPage(tester, phone, scale, bold);
          unawaited(
            pickEventTime(
              page,
              time: const TimeOfDay(hour: 22, minute: 45),
              now: TimeOfDay.fromDateTime(testToday),
              onChanged: (_) {},
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(TimePickerDialog), findsOneWidget);
          await expectPickerHolds(
            tester,
            scale,
            cap: ComponentAmounts.wheelTextScaleMax,
          );
        });
      }
    }
  }
}
