// How the Buy screen moves (plus-1 Part B): Motion 66, it opens, picks and
// is pulled down; Motion 67, it turns into the thank-you; and both with
// Reduce Motion on.
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/plus/buy/buy_offer_view.dart';
import 'package:rounds/features/plus/buy/buy_outcome.dart';
import 'package:rounds/features/plus/buy/buy_photo_fan.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/buy/buy_sheet.dart';
import 'package:rounds/features/plus/buy/thanks_confetti.dart';
import 'package:rounds/features/plus/buy/thanks_faces.dart';
import 'package:rounds/features/plus/buy/thanks_view.dart';

import '../../../support/reachable.dart';
import '../../../support/app_harness.dart';
import 'buy_test_kit.dart';

void main() {
  /// Where the left photo's middle is, from the middle one's.
  double fanned(WidgetTester tester) {
    final photos = find.descendant(
      of: find.byType(BuyPhotoFan),
      matching: find.byType(Image),
    );
    final middles = [
      for (var i = 0; i < 3; i++) tester.getCenter(photos.at(i)).dx,
    ]..sort();
    return middles.last - middles.first;
  }

  /// Rounds+ comes on under a purchase, up to the first frame of the
  /// thank-you.
  Future<BuyWorld> turning(WidgetTester tester) async {
    final world = BuyWorld();
    await world.open(tester);
    await pay(tester);
    world.turnOn();
    for (var i = 0; i < 5 && find.byType(ThanksView).evaluate().isEmpty; i++) {
      await tester.pump();
    }
    expect(find.byType(ThanksView), findsOne);
    return world;
  }

  final firstFace = find
      .descendant(
        of: find.byType(ThanksFaces),
        matching: find.byType(AppAvatar),
      )
      .first;

  Iterable<double> confetti(WidgetTester tester) => tester
      .widgetList<Opacity>(
        find.descendant(
          of: find.byType(ThanksConfetti),
          matching: find.byType(Opacity),
        ),
      )
      .map((one) => one.opacity);

  group('Motion 66', () {
    testWidgets('it rises and leaves on Settle, fast at first each way', (
      tester,
    ) async {
      double down() => tester.getTopLeft(find.byType(BuyScreen)).dy;
      final height = everydayPhone.size.height;
      final half = AppDurations.durationBase ~/ 2;
      final settled = AppEasing.easeSettle.transform(.5);

      final world = BuyWorld();
      await world.open(tester, settle: false);
      await tester.pump(half);
      expect(down(), closeTo(height * (1 - settled), 1));
      await tester.pumpAndSettle();
      expect(down(), 0);

      world.router.pop(BuyOutcome.nothing);
      await tester.pump();
      await tester.pump(half);
      expect(down(), closeTo(height * settled, 1));
      await tester.pumpAndSettle();
      expect(find.byType(BuyScreen), findsNothing);
    });

    testWidgets('the photos fan out as the screen comes up', (tester) async {
      await BuyWorld().open(tester, settle: false);
      await tester.pump(AppDurations.durationFast ~/ 2);
      final piled = fanned(tester);
      await tester.pumpAndSettle();
      expect(fanned(tester), greaterThan(piled + PlusBuyAmounts.fanOuter));
    });

    testWidgets('pulled past the point, it closes and the page under it was '
        'there all along', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      expect(find.byType(HomeScreen), findsNothing);
      final finger = await tester.startGesture(const Offset(195, 300));
      await finger.moveBy(const Offset(0, kTouchSlop + 1));
      await finger.moveBy(const Offset(0, PlusBuyAmounts.pullCloses + 10));
      await tester.pump();
      expect(find.byType(HomeScreen), findsOne);
      expect(
        tester.getTopLeft(find.byType(BuyOfferView)).dy,
        greaterThan(PlusBuyAmounts.pullCloses),
      );
      expect(world.closed, isFalse);
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(BuyScreen), findsNothing);
      expect(world.outcome, BuyOutcome.nothing);
    });

    testWidgets('pulled a little, it goes back up', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      final finger = await tester.startGesture(const Offset(195, 300));
      await finger.moveBy(const Offset(0, kTouchSlop + 1));
      await finger.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(find.byType(BuyOfferView)).dy, greaterThan(20));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(BuyOfferView)).dy, 0);
      expect(find.byType(HomeScreen), findsNothing);
      expect(world.closed, isFalse);
    });

    testWidgets('a short flick down closes it', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await tester.fling(find.byType(BuyOfferView), const Offset(0, 80), 1500);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
      expect(find.byType(BuyScreen), findsNothing);
    });
  });

  group('Motion 67', () {
    testWidgets('the plum grows down from where the sheet was, and never '
        'jumps', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      final before = tester.getTopLeft(find.byType(BuySheet)).dy;
      await pay(tester);
      world.turnOn();
      while (find.byType(ThanksView).evaluate().isEmpty) {
        await tester.pump();
      }
      final sheet = find.descendant(
        of: find.byType(ThanksView),
        matching: find.byType(BuySheet),
      );
      final first = tester.getTopLeft(sheet).dy;
      expect(first, moreOrLessEquals(before, epsilon: 1));
      var last = first;
      for (var i = 0; i < 10; i++) {
        await tester.pump(AppDurations.durationBase ~/ 10);
        final now = tester.getTopLeft(sheet).dy;
        expect(now, greaterThanOrEqualTo(last - 0.01));
        last = now;
      }
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(sheet).dy, greaterThan(first));
    });

    testWidgets('the photos stay fanned out as the offer fades', (
      tester,
    ) async {
      final world = BuyWorld();
      await world.open(tester);
      final out = fanned(tester);
      await pay(tester);
      world.turnOn();
      while (find.byType(ThanksView).evaluate().isEmpty) {
        await tester.pump();
      }
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(fanned(tester), out);
      await tester.pumpAndSettle();
      expect(find.byType(BuyOfferView), findsNothing);
    });

    testWidgets('the faces pop in one after another, with one light tap as '
        'they start', (tester) async {
      final haptics = hearHaptics(tester);
      await turning(tester);
      haptics.clear();
      expect(paintedOpacity(tester, firstFace), 0);
      await tester.pump(PlusBuyTiming.facesAfter ~/ 2);
      expect(haptics, isEmpty);
      await tester.pump(PlusBuyTiming.facesAfter ~/ 2);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      await tester.pump();
      await tester.pump(AppDurations.durationStagger);
      final last = find
          .descendant(
            of: find.byType(ThanksFaces),
            matching: find.byType(AppAvatar),
          )
          .last;
      expect(paintedOpacity(tester, firstFace), greaterThan(0));
      expect(paintedOpacity(tester, last), 0);
      await tester.pumpAndSettle();
      expect(paintedOpacity(tester, last), 1);
      expect(haptics, hasLength(1));
      expect(confetti(tester), everyElement(1));
    });
  });

  group('with Reduce Motion on', () {
    testWidgets('the photos are out from the start', (tester) async {
      reduceMotion(tester);
      await BuyWorld().open(tester, settle: false);
      final first = fanned(tester);
      await tester.pumpAndSettle();
      expect(first, fanned(tester));
    });

    testWidgets('the thank-you is there whole under one fade, confetti '
        'already down', (tester) async {
      reduceMotion(tester);
      final haptics = hearHaptics(tester);
      await turning(tester);
      final faces = tester.getRect(firstFace);
      final sheet = find.descendant(
        of: find.byType(ThanksView),
        matching: find.byType(BuySheet),
      );
      final top = tester.getTopLeft(sheet).dy;
      expect(paintedOpacity(tester, firstFace), 1);
      expect(confetti(tester), everyElement(1));
      expect(
        haptics.where((one) => one == 'HapticFeedbackType.lightImpact'),
        isNotEmpty,
      );
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(
        paintedOpacity(tester, find.byType(BuyPhotoFan)),
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BuyOfferView), findsNothing);
      expect(tester.getRect(firstFace), faces);
      expect(tester.getTopLeft(sheet).dy, top);
    });

    testWidgets('it still follows the finger down', (tester) async {
      reduceMotion(tester);
      final world = BuyWorld();
      await world.open(tester);
      await tester.fling(find.byType(BuyOfferView), const Offset(0, 80), 1500);
      await tester.pumpAndSettle();
      expect(world.closed, isTrue);
    });
  });
}
