// The Repeats sheet holds on the smallest and the largest phone, at the
// default, twice and the largest text: every tile, and under Custom the
// switch and the stepper, can be reached, nothing is clipped and no word
// is broken (MvpCreateRepeatsCustom).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/repeat_tile.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'event_form_support.dart';

/// Wednesday, Dec 30, 2026.
const december30 = CalendarDay(2026, 12, 30);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Repeats with Custom open: nothing is clipped $where', (
        tester,
      ) async {
        final world = FormWorld();
        final id = world.events.addEvent(
          groupId: world.groupId,
          creatorId: sam.id,
          title: 'Book club',
          // Wednesday, Dec 30: the longest weekday and a fifth one.
          start: const StartsOn(december30),
          repeat: const EventRepeat(RepeatUnit.month, 12),
        );
        await world.pump(tester, phone: phone, textScale: scale);
        await openEdit(tester, id);
        await tapShown(
          tester,
          find.widgetWithText(AppListRow, strings.eventFormRepeatsLabel),
        );
        expect(tester.takeException(), isNull);
        final sheet = find.byType(AppSheetPanel);
        expect(find.byType(AppStepper), findsOneWidget);

        for (final tile in tester.widgetList<RepeatTile>(
          find.byType(RepeatTile),
        )) {
          await expectReachable(
            tester,
            find.widgetWithText(RepeatTile, tile.title),
          );
        }
        expect(
          find.text('Every other Wednesday'),
          findsOneWidget,
          reason: 'the longest second line is drawn',
        );
        await expectReachable(
          tester,
          find.descendant(
            of: find.byType(AppViewSwitch<RepeatUnit>),
            matching: find.text(strings.eventRepeatMonths),
          ),
        );
        await expectReachable(
          tester,
          find.bySemanticsLabel(strings.stepperMore),
        );
        await expectReachable(
          tester,
          find.bySemanticsLabel(strings.stepperFewer),
        );
        await expectReachable(
          tester,
          find.descendant(
            of: find.byType(AppStepper),
            matching: find.text('12'),
          ),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: sheet);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
