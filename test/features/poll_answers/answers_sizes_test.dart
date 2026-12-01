// Everyone's answers holds on the smallest, an everyday and the largest
// phone, at 1x, 2x and 3.1x text (decision 28). Sprint 7's Done-when line,
// "Five days and seven names fit on the smallest phone with no sideways
// scrolling", is the first test: every day's column, every answer and
// every total sits inside the screen, nothing scrolls sideways, and the
// name column stays two date tiles wide. No word breaks unless it is
// wider than all the room it could have; a name ends in "…" by design.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/poll_answers/answers_cells.dart';
import 'package:rounds/features/poll_answers/answers_screen.dart';
import 'package:rounds/features/poll_answers/answers_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'answers_support.dart';

/// Names as long as a first name can be.
const longNames = [
  'Maximiliana Wolfeschlegelstein',
  'Bartholomew Featherstonehaugh',
];

/// The room the grid gives a name: its inside, less the day columns and
/// their gaps (the boards' column sum), less the face and its gap.
double nameRoom(WidgetTester tester, int days) {
  final inside = tester.getRect(grid).width - AppSpacing.space4 * 2;
  final column = math.min(
    AppSizes.dateTile,
    (inside - AppSizes.dateTile * 2 - AppSpacing.space2 * days) / days,
  );
  return inside -
      days * (column + AppSpacing.space2) -
      AppSizes.avatarXs -
      AppSpacing.space2;
}

/// The names in the grid cut inside their widest word where that word, as
/// drawn, with the "…" after it, is wider than [nameRoom]: no layout of
/// the grid could keep it whole. Any other cut fails.
Set<String> namesWiderThanTheirRoom(WidgetTester tester, int days) {
  final room = nameRoom(tester, days);
  final wider = <String>{};
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    find.descendant(of: grid, matching: find.byType(RichText)),
  )) {
    if (paragraph.maxLines != 1 ||
        paragraph.overflow != TextOverflow.ellipsis) {
      continue;
    }
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    final ellipsis = TextPainter(
      text: TextSpan(text: '…', style: paragraph.text.style),
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();
    final widest = painter.minIntrinsicWidth;
    if (paragraph.size.width < widest - 0.01 &&
        widest + ellipsis.width > room) {
      wider.add(paragraph.text.toPlainText());
    }
    painter.dispose();
    ellipsis.dispose();
  }
  return wider;
}

/// Checks nothing on Everyone's answers scrolls sideways, and that every
/// day tile, answer and total lies inside the screen's width, whole.
Future<void> expectNoSidewaysScroll(WidgetTester tester) async {
  for (final scrollable in tester.widgetList<Scrollable>(
    onAnswers(find.byType(Scrollable)),
  )) {
    expect(
      axisDirectionToAxis(scrollable.axisDirection),
      Axis.vertical,
      reason: 'something on Everyone\'s answers scrolls sideways',
    );
  }
  final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  final gridBox = tester.getRect(grid);
  expect(gridBox.left, greaterThanOrEqualTo(0));
  expect(gridBox.right, lessThanOrEqualTo(width + 0.01));
  for (final type in [AnswersDayTile, AnswerMark, AnswersTotal]) {
    for (final element
        in find.descendant(of: grid, matching: find.byType(type)).evaluate()) {
      final box = tester.getRect(find.byElementPredicate((e) => e == element));
      expect(
        box.left >= gridBox.left - 0.01 && box.right <= gridBox.right + 0.01,
        isTrue,
        reason: '$type at $box runs out of the grid at $gridBox',
      );
    }
  }
  // Each answer is drawn whole in its column: never wider than it.
  for (final paragraph in tester.renderObjectList<RenderBox>(
    find.descendant(of: grid, matching: find.byType(AnswerMark)),
  )) {
    expect(paragraph.size.width, lessThanOrEqualTo(AppSizes.dateTile + 0.01));
  }
}

void main() {
  setUpAll(loadRoboto);

  for (final scale in phoneTextScales) {
    testWidgets('Done when: five days and seven names fit on the smallest '
        'phone with no sideways scrolling, at ${scale}x text', (tester) async {
      final world = AnswersWorld(jordan);
      final id = world.gameNight(days: fiveDays);
      world
        ..votes(id, jordan, [true, true, false, true, true])
        ..votes(id, riley, [false, true, true, false, true])
        ..votes(id, casey, [true, false, true, true, false])
        ..votes(id, morgan, [false, true, false, true, true])
        ..votes(id, taylor, [true, true, true, false, false]);
      await world.pump(tester, phone: smallestPhone, textScale: scale);
      await openAnswers(tester, id);
      expect(tester.takeException(), isNull);

      expect(namesDown(tester), hasLength(7));
      expect(
        onAnswers(find.byType(AnswersDayTile)),
        findsNWidgets(fiveDays.length),
      );
      await expectNoSidewaysScroll(tester);
      // The name column keeps two date tiles' width.
      expect(
        nameRoom(tester, fiveDays.length) +
            AppSizes.avatarXs +
            AppSpacing.space2,
        greaterThanOrEqualTo(AppSizes.dateTile * 2 - 0.01),
      );
      // Every row's last answer, and the last total, can be seen whole.
      for (final finder in [
        find.descendant(of: grid, matching: find.byType(AnswerMark)).last,
        find.descendant(of: grid, matching: find.byType(AnswersTotal)).last,
        find.descendant(of: grid, matching: find.byType(AnswersDayTile)).last,
      ]) {
        await expectReachable(tester, finder, tappable: false, whole: true);
      }
      // The seven names all fit the column at the default size, so at any
      // size each reads whole: a larger size gives way before a name is
      // cut to "S…".
      for (final name in ['You', 'Sam', 'Riley', 'Casey', 'Morgan', 'Alex']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: grid, matching: find.text(name)),
        );
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: '"$name" is cut at ${scale}x',
        );
      }
      expectNoBrokenWordsWithEllipses(
        tester,
        within: find.byType(AnswersScreen),
        widerThanBox: namesWiderThanTheirRoom(tester, fiveDays.length),
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('three days with long names and a long title: nothing is '
          'clipped $where', (tester) async {
        final world = AnswersWorld(jordan);
        for (final name in longNames) {
          world.crew.addMember(world.groupId, name);
        }
        final id = world.gameNight(
          title: 'Game night, takeout and a very long walk by the lake',
        );
        world
          ..votes(id, jordan, [true, true, false])
          ..votesOf(id, longNames.first, [false, true, false]);
        await world.pump(tester, phone: phone, textScale: scale);
        await openAnswers(tester, id);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onAnswers(find.byType(TopBarBack)));
        for (final words in [
          strings.pollAnswersTitle,
          '3 of 9 have answered. Saturday is ahead.',
          'All 7 PM',
          strings.pollAnswersTotal,
        ]) {
          await expectReachable(
            tester,
            onAnswers(find.text(words)),
            tappable: false,
          );
        }
        await expectNoSidewaysScroll(tester);
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(AnswersScreen),
          widerThanBox: namesWiderThanTheirRoom(tester, 3),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('its skeleton fits $where', (tester) async {
        final world = AnswersWorld(jordan);
        final id = world.gameNight();
        await world.pump(tester, phone: phone, textScale: scale);
        final hold = world.events.hold = Completer();
        await openAnswers(tester, id, settle: false);
        await tester.pump(LoadingTiming.quietFor * 2);
        expect(onAnswers(find.byType(AnswersSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        hold.complete();
        world.events.hold = null;
        await tester.pumpAndSettle();
      });

      testWidgets('its error state fits $where', (tester) async {
        final world = AnswersWorld(jordan);
        final id = world.gameNight();
        await world.pump(tester, phone: phone, textScale: scale);
        world.events.eventError = const EventsFailure(
          EventsProblem.unreachable,
        );
        await openAnswers(tester, id);
        await expectReachable(
          tester,
          onAnswers(find.text(strings.errorStateTryAgain)),
          whole: true,
        );
        expectNoBrokenWords(tester, within: find.byType(AnswersScreen));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
