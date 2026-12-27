// limits-1, Part C: Everyone's answers for a poll of more days than fit
// across (V2DaysTenGrid, V2DaysTenGridEnd, V2DaysTenGridLarge; Motion 75 ·
// Up to 10 days). Builds 5: "the names stay put while the days slide".
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/poll_answers/answers_cells.dart';
import 'package:rounds/features/poll_answers/answers_screen.dart';
import 'package:rounds/features/poll_answers/answers_slide.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import 'answers_support.dart';

Finder get dayTilesAcross =>
    find.descendant(of: grid, matching: find.byType(AnswersDayTile));

/// The left edge of each day's tile, in order.
List<double> dayLefts(WidgetTester tester) => [
  for (var i = 0; i < 10; i++) tester.getTopLeft(dayTilesAcross.at(i)).dx,
];

/// Where the days are cut off: the first row's slide.
Rect daysWindow(WidgetTester tester) => tester.getRect(
  find.descendant(of: grid, matching: find.byType(AnswersSlid)).first,
);

void main() {
  setUpAll(loadRoboto);

  testWidgets('ten days: every name, every answer and every total is '
      'there, and the days run past the card\'s edge', (tester) async {
    final world = AnswersWorld(sam);
    final id = world.tenDayGameNight();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(
      onAnswers(find.text('6 of 7 have answered. Sat, Dec 5 is ahead.')),
      findsOneWidget,
    );
    expect(namesDown(tester), hasLength(7));
    expect(dayTilesAcross, findsNWidgets(10));
    expect(totalsAcross(tester), [4, 5, 3, 3, 4, 2, 1, 3, 2, 0]);
    expect(marksDown(tester).first, [
      true,
      true,
      true,
      false,
      false,
      false,
      false,
      false,
      false,
      false,
    ]);
    expect(marksDown(tester).last, List<bool?>.filled(10, null));
    expect(tintedAcross(tester), [for (var i = 0; i < 10; i++) i == 1]);

    // The first day starts the window, its gap before it as every
    // column's is; the last is past its end.
    final window = daysWindow(tester);
    final lefts = dayLefts(tester);
    expect(lefts.first, window.left + AppSpacing.space2);
    expect(lefts.last, greaterThan(window.right));
    // The window runs to the card's own edge.
    expect(
      window.right,
      moreOrLessEquals(tester.getRect(grid).right, epsilon: 1.5),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the names stay put while the days slide, every row '
      'together, and letting go stops on a whole day', (tester) async {
    final world = AnswersWorld(sam);
    final id = world.tenDayGameNight();
    await world.pump(tester);
    await openAnswers(tester, id);

    final names = [
      for (final name in ['You', 'Jordan', 'Alex', 'Can make it'])
        tester.getRect(find.descendant(of: grid, matching: find.text(name))),
    ];
    final before = dayLefts(tester);
    final step = before[1] - before[0];
    final window = daysWindow(tester);
    Offset lastTotal() => tester.getTopLeft(
      find.descendant(of: grid, matching: find.byType(AnswersTotal)).last,
    );
    final total = lastTotal();

    // A finger on a row of answers, not on the day tiles.
    final gesture = await tester.startGesture(
      tester.getCenter(
        find.descendant(of: grid, matching: find.byType(AnswerMark)).at(12),
      ),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(Offset(-step * 1.4, 0));
    await tester.pump();
    final under = dayLefts(tester);
    // Under the finger the days follow it, wherever that is.
    expect(under.first, lessThan(before.first - step));
    expect((before.first - under.first) % step, greaterThan(1));
    // Every row moved as far.
    expect(lastTotal().dx - total.dx, moreOrLessEquals(under[9] - before[9]));
    expect(lastTotal().dy, total.dy);

    await gesture.up();
    await tester.pumpAndSettle();
    final rest = dayLefts(tester);
    final moved = before.first - rest.first;
    expect(moved, greaterThan(0));
    // A whole number of days.
    expect((moved / step - (moved / step).round()).abs() * step, lessThan(0.5));
    expect(
      rest.any((left) => (left - window.left - AppSpacing.space2).abs() < 0.5),
      isTrue,
      reason: 'a day starts the window',
    );

    for (final (i, name) in ['You', 'Jordan', 'Alex', 'Can make it'].indexed) {
      expect(
        tester.getRect(find.descendant(of: grid, matching: find.text(name))),
        names[i],
      );
    }
    // The page itself didn't go anywhere.
    expect(find.byType(AnswersScreen), findsOneWidget);
  });

  testWidgets('slid all the way, the last day ends at the card\'s inside '
      'edge and the slide stops there (V2DaysTenGridEnd)', (tester) async {
    final world = AnswersWorld(sam);
    final id = world.tenDayGameNight();
    await world.pump(tester);
    await openAnswers(tester, id);
    final card = tester.getRect(grid);

    await tester.drag(dayTilesAcross.first, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    final last = tester.getRect(dayTilesAcross.last);
    expect(
      last.right,
      moreOrLessEquals(card.right - AppSpacing.space4, epsilon: 1.5),
    );
    final lefts = dayLefts(tester);

    await tester.drag(dayTilesAcross.last, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(dayLefts(tester), lefts);

    // And back to the start.
    await tester.drag(dayTilesAcross.last, const Offset(3000, 0));
    await tester.pumpAndSettle();
    expect(dayLefts(tester).first, daysWindow(tester).left + AppSpacing.space2);
  });

  testWidgets('the days fade into the card at the side more of them wait '
      'on: the end before any slide, both in between, the start at the end '
      '(V2DaysTenGrid, V2DaysTenGridEnd)', (tester) async {
    final world = AnswersWorld(sam);
    final id = world.tenDayGameNight();
    await world.pump(tester);
    await openAnswers(tester, id);

    // The two fades, start then end: how strong each is.
    List<double> fades() => [
      for (final fade in tester.widgetList<Opacity>(
        find.descendant(
          of: grid,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Opacity &&
                widget.child is SizedBox &&
                (widget.child! as SizedBox).child is DecoratedBox,
          ),
        ),
      ))
        fade.opacity,
    ];
    expect(fades(), [0, 1]);

    // One day along, both sides have more.
    await tester.drag(dayTilesAcross.first, const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(fades(), [1, 1]);

    await tester.drag(dayTilesAcross.at(4), const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(fades(), [1, 0]);
  });

  testWidgets('a poll of five days doesn\'t slide: it is as it was', (
    tester,
  ) async {
    final world = AnswersWorld(jordan);
    final id = world.gameNight(days: fiveDays);
    await world.pump(tester);
    await openAnswers(tester, id);
    expect(find.byType(AnswersSlide), findsNothing);
    expect(find.byType(AnswersSlid), findsNothing);
  });

  testWidgets('six days slide, in columns as wide as five have', (
    tester,
  ) async {
    final five = AnswersWorld(jordan);
    final fiveId = five.gameNight(days: fiveDays);
    await five.pump(tester);
    await openAnswers(tester, fiveId);
    final width = tester.getSize(dayTilesAcross.first).width;

    final six = AnswersWorld(jordan);
    final sixId = six.gameNight(days: tenDays.sublist(0, 6));
    await six.pump(tester);
    await openAnswers(tester, sixId);
    expect(find.byType(AnswersSlide), findsOneWidget);
    expect(tester.getSize(dayTilesAcross.first).width, width);
  });

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('ten days and seven names hold on the ${phone.name} at '
          '${scale}x text', (tester) async {
        final world = AnswersWorld(sam);
        final id = world.tenDayGameNight();
        await world.pump(tester, phone: phone, textScale: scale);
        await openAnswers(tester, id);
        expect(tester.takeException(), isNull);
        expect(dayTilesAcross, findsNWidgets(10));

        final card = tester.getRect(grid);
        final window = daysWindow(tester);
        // The names keep their room, and the days room for a whole day
        // and the start of the next, so each can be read whole.
        final column = tester.getSize(dayTilesAcross.first).width;
        expect(window.width, greaterThan(column + AppSpacing.space2 * 2));
        expect(window.left, greaterThan(card.left + AppSpacing.space4));
        // No name is cut: the seven first names all read whole.
        for (final name in ['You', 'Jordan', 'Morgan', 'Taylor', 'Alex']) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: grid, matching: find.text(name)),
          );
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: '"$name" is cut at ${scale}x',
          );
          final box = tester.getRect(
            find.descendant(of: grid, matching: find.text(name)),
          );
          expect(box.right, lessThanOrEqualTo(window.left + 0.01));
        }
        // Every day can be slid to.
        await tester.drag(dayTilesAcross.first, const Offset(-4000, 0));
        await tester.pumpAndSettle();
        final last = tester.getRect(dayTilesAcross.last);
        expect(last.left, greaterThanOrEqualTo(window.left - 0.01));
        expect(last.right, greaterThan(window.left + column - 0.01));
        expect(last.right, lessThanOrEqualTo(card.right + 0.01));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
