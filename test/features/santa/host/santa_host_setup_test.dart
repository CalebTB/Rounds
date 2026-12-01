// Host setup (MvpSantaHost, MvpSantaPair, MvpSantaDraw, Motion 24): the
// gift limit, the pairs and Add a pair, who's in (its Nudge is in
// santa_host_nudge_test.dart), and Draw names with its
// confirm sheet and each way the draw comes out.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/santa_limits.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/widgets/drawing_names.dart';

import '../../../support/fake_limits_repository.dart';
import '../santa_widgets_kit.dart' show frames;
import 'host_kit.dart';

Finder get _giftField => find.byType(TextField);

Finder _button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(AppButton));

bool _addPairTappable(WidgetTester tester) =>
    tester
        .widget<Pressable>(
          find
              .ancestor(
                of: find.text(strings.santaHostAddPair),
                matching: find.byType(Pressable),
              )
              .first,
        )
        .onTap !=
    null;

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(_button(label).first).onPressed != null;

/// Opens the confirm sheet and taps its Draw names.
Future<void> _confirmDraw(WidgetTester tester) async {
  await tester.tap(find.text(strings.santaHostDrawNames));
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.santaHostDrawNames).last);
  await tester.pump();
}

/// Plays the ring to its end: a beat at least, then the close.
Future<void> _playRing(WidgetTester tester) async {
  await frames(tester, const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

void main() {
  group('gift limit', () {
    testWidgets('empty is None, and a typed limit saves on leaving', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      expect(find.text(strings.santaHostGiftLimit), findsOneWidget);
      expect(find.text(strings.santaHostGiftLimitNone), findsWidgets);

      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '030');
      expect(find.text(strings.santaHostDollars('30')), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(santa.limitsSet, [30]);
      expect(santa.budgetCents, 3000);
      expect(find.text(strings.santaHostDollars('30')), findsOneWidget);
    });

    testWidgets('the saved limit shows, and clearing it saves none', (
      tester,
    ) async {
      final santa = theSwap()..budgetCents = 3000;
      await pumpHostSetup(tester, santa);
      expect(find.text(strings.santaHostDollars('30')), findsOneWidget);

      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(santa.limitsSet, [null]);
    });

    testWidgets('a limit over the largest is refused under the field', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '2000');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(santa.limitsSet, isEmpty);
      expect(find.text(strings.santaHostGiftLimitTooHigh(1000)), findsOne);
    });

    testWidgets('a limit the server refuses shows the field error', (
      tester,
    ) async {
      final santa = theSwap()
        ..setupFailure = const SantaFailure(SantaProblem.badField);
      await pumpHostSetup(tester, santa);
      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '40');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(strings.santaHostGiftLimitTooHigh(1000)), findsOne);
    });

    testWidgets('a failed save puts the saved limit back, with a toast', (
      tester,
    ) async {
      final santa = theSwap()
        ..budgetCents = 3000
        ..setupFailure = const SantaFailure(SantaProblem.unreachable);
      await pumpHostSetup(tester, santa);
      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '45');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text(strings.santaHostGiftLimitFailed), findsOneWidget);
      expect(find.text(strings.santaHostDollars('30')), findsOneWidget);

      santa.setupFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(santa.limitsSet, [45, 45]);
      expect(find.text(strings.santaHostDollars('45')), findsOneWidget);
    });
  });

  group("can't draw each other", () {
    testWidgets('each pair is a row with both names, removed by its ×', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      expect(find.text(strings.santaHostCantDraw.toUpperCase()), findsOne);
      expect(find.text(names), findsOneWidget);

      await tester.tap(
        find.bySemanticsLabel(strings.santaHostRemovePair(names)),
      );
      await tester.pumpAndSettle();
      expect(santa.pairsRemoved, [SantaPair(jordan.id, alex.id)]);
      expect(find.text(names), findsNothing);
    });

    testWidgets('a failed removal keeps the pair, with a toast', (
      tester,
    ) async {
      final santa = theSwap()
        ..setupFailure = const SantaFailure(SantaProblem.unreachable);
      await pumpHostSetup(tester, santa);
      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      await tester.tap(
        find.bySemanticsLabel(strings.santaHostRemovePair(names)),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.santaHostRemovePairFailed), findsOneWidget);
      expect(find.text(names), findsOneWidget);
    });
  });

  group('Add a pair', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text(strings.santaHostAddPair));
      await tester.pumpAndSettle();
    }

    testWidgets('lists who is in, you first, and waits for two', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      await openSheet(tester);

      expect(find.text(strings.santaHostPairTitle), findsOneWidget);
      expect(find.text(strings.santaHostPairNote), findsOneWidget);
      final tiles = find.byType(AppPersonTile);
      expect(tiles, findsNWidgets(3));
      expect(
        [for (final tile in tester.widgetList<AppPersonTile>(tiles)) tile.name],
        [strings.santaHostYou, alex.firstName, jordan.firstName],
      );
      expect(find.text(riley.firstName), findsNothing);
      expect(find.bySemanticsLabel(strings.sheetClose), findsOneWidget);
      expect(_enabled(tester, strings.santaHostAddThisPair), isFalse);

      await tester.tap(find.text(strings.santaHostYou));
      await tester.pumpAndSettle();
      expect(_enabled(tester, strings.santaHostAddThisPair), isFalse);
    });

    testWidgets('two picked says so, and adds the pair', (tester) async {
      final santa = theSwap()..pairs.clear();
      await pumpHostSetup(tester, santa);
      await openSheet(tester);
      await tester.tap(find.text(jordan.firstName));
      await tester.tap(find.text(alex.firstName));
      await tester.pumpAndSettle();

      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      expect(
        find.text(strings.santaHostPairWontDraw(names), findRichText: true),
        findsOneWidget,
      );
      expect(_enabled(tester, strings.santaHostAddThisPair), isTrue);

      await tester.tap(find.text(strings.santaHostAddThisPair));
      await tester.pumpAndSettle();
      expect(santa.pairsAdded, [SantaPair(jordan.id, alex.id)]);
      expect(find.text(strings.santaHostPairTitle), findsNothing);
      expect(find.text(names), findsOneWidget);
    });

    testWidgets('a third pick takes the place of the first', (tester) async {
      final santa = theSwap()..pairs.clear();
      await pumpHostSetup(tester, santa);
      await openSheet(tester);
      for (final name in [
        strings.santaHostYou,
        jordan.firstName,
        alex.firstName,
      ]) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
      }
      final picked = {
        for (final tile in tester.widgetList<AppPersonTile>(
          find.byType(AppPersonTile),
        ))
          tile.name: tile.picked,
      };
      expect(picked, {
        strings.santaHostYou: false,
        alex.firstName: true,
        jordan.firstName: true,
      });
    });

    testWidgets("a pair already added can't be added again", (tester) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      await openSheet(tester);
      await tester.tap(find.text(jordan.firstName).last);
      await tester.tap(find.text(alex.firstName).last);
      await tester.pumpAndSettle();

      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      expect(
        find.text(strings.santaHostPairAlready(names), findRichText: true),
        findsOneWidget,
      );
      expect(_enabled(tester, strings.santaHostAddThisPair), isFalse);
    });

    testWidgets('closing the sheet adds nothing', (tester) async {
      final santa = theSwap()..pairs.clear();
      await pumpHostSetup(tester, santa);
      await openSheet(tester);
      await tester.tap(find.text(jordan.firstName));
      await tester.tap(find.text(alex.firstName));
      await tester.tap(find.bySemanticsLabel(strings.sheetClose));
      await tester.pumpAndSettle();
      expect(santa.pairsAdded, isEmpty);
    });
  });

  group("who's in", () {
    testWidgets('counts who is in and names who has not answered, each '
        'with Nudge', (tester) async {
      await pumpHostSetup(tester, theSwap());
      expect(find.text(strings.santaHostWhosIn.toUpperCase()), findsOne);
      expect(find.text(strings.santaHostInCount(3)), findsOneWidget);
      expect(
        find.text(strings.santaHostNotAnswered(riley.firstName)),
        findsOneWidget,
      );
      expect(
        find.text(strings.santaHostNotAnswered(casey.firstName)),
        findsOneWidget,
      );
      // Sprint 6: the board's Nudge, on each of their rows (Sprint 3,
      // decision 9, held it back until pushes).
      expect(find.byType(NudgeButton), findsNWidgets(2));
      expect(find.text(strings.nudgeButton), findsNWidgets(2));
    });

    testWidgets('the host who has not answered is "You"', (tester) async {
      final santa = theSwap()..answers.remove(sam.id);
      await pumpHostSetup(tester, santa);
      expect(find.text(strings.santaHostYouNotAnswered), findsOneWidget);
      expect(find.text(strings.santaHostInCount(2)), findsOneWidget);
    });
  });

  group('Draw names', () {
    testWidgets('waits for the fewest a draw takes, with its line', (
      tester,
    ) async {
      final santa = theSwap()..answers.remove(alex.id);
      await pumpHostSetup(tester, santa);
      expect(_enabled(tester, strings.santaHostDrawNames), isFalse);
      expect(find.text(strings.santaHostDrawHint(3)), findsOneWidget);

      await tester.tap(find.text(strings.santaHostDrawNames));
      await tester.pumpAndSettle();
      expect(find.text(strings.santaHostDrawTitle(2)), findsNothing);
    });

    testWidgets('the fewest comes from the limits', (tester) async {
      final limits = FakeLimitsRepository()
        ..santa = const SantaLimits(
          minPeople: 4,
          budgetMaxCents: 100000,
          note: 500,
          links: 10,
          linkName: 60,
          linkUrl: 2000,
        );
      await pumpHostSetup(tester, theSwap(), limits: limits);
      expect(_enabled(tester, strings.santaHostDrawNames), isFalse);
      expect(find.text(strings.santaHostDrawHint(4)), findsOneWidget);
    });

    testWidgets('asks first, and Not yet draws nothing', (tester) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      await tester.tap(find.text(strings.santaHostDrawNames));
      await tester.pumpAndSettle();

      expect(find.text(strings.santaHostDrawTitle(3)), findsOneWidget);
      expect(find.text(strings.santaHostDrawBody), findsOneWidget);
      expect(find.bySemanticsLabel(strings.sheetClose), findsOneWidget);
      await tester.tap(find.text(strings.santaHostDrawNotYet));
      await tester.pumpAndSettle();
      expect(santa.draws, 0);
      expect(find.text(strings.santaHostDrawTitle(3)), findsNothing);
    });

    testWidgets('drawn: the ring plays to its end, then the screen moves on', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      await _confirmDraw(tester);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(DrawingNames), findsOneWidget);
      expect(santa.draws, 1);
      // Drawn and read again, but the ring hasn't closed yet.
      await tester.pump(const Duration(milliseconds: 300));
      expect(santa.drawnAt, isNotNull);
      expect(find.text(drawnMarker), findsNothing);

      await _playRing(tester);
      expect(find.text(drawnMarker), findsOneWidget);
      expect(find.byType(DrawingNames), findsNothing);
    });

    testWidgets('with Reduce Motion on, the draw still plays to its end', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa, reduceMotion: true);
      await _confirmDraw(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(DrawingNames), findsOneWidget);
      await _playRing(tester);
      expect(santa.draws, 1);
      expect(find.text(drawnMarker), findsOneWidget);
    });

    testWidgets('impossible pairs: the setup comes back and says so', (
      tester,
    ) async {
      final santa = theSwap()
        ..drawFailure = const SantaFailure(SantaProblem.impossible);
      await pumpHostSetup(tester, santa);
      await _confirmDraw(tester);
      await _playRing(tester);

      expect(find.byType(DrawingNames), findsNothing);
      expect(find.text(strings.santaHostPairsImpossible), findsOneWidget);
      expect(find.text(strings.santaHostDrawNames), findsOneWidget);
      expect(santa.drawnAt, isNull);
      expect(santa.pairs, isNotEmpty);

      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      await tester.tap(
        find.bySemanticsLabel(strings.santaHostRemovePair(names)),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.santaHostPairsImpossible), findsNothing);
    });

    for (final (problem, words) in [
      (SantaProblem.unreachable, () => strings.santaHostDrawFailed),
      (SantaProblem.tooFew, () => strings.santaHostDrawTooFew),
      (SantaProblem.notFound, () => strings.santaHostSetupGone),
    ]) {
      testWidgets('${problem.name}: the setup comes back with its toast', (
        tester,
      ) async {
        final santa = theSwap()..drawFailure = SantaFailure(problem);
        await pumpHostSetup(tester, santa);
        await _confirmDraw(tester);
        await _playRing(tester);

        expect(find.byType(DrawingNames), findsNothing);
        expect(find.text(words()), findsOneWidget);
        expect(find.text(strings.santaHostDrawNames), findsOneWidget);
        expect(santa.drawnAt, isNull);
      });
    }

    testWidgets('a failed draw tried again from the toast draws', (
      tester,
    ) async {
      final santa = theSwap()
        ..drawFailure = const SantaFailure(SantaProblem.unreachable);
      await pumpHostSetup(tester, santa);
      await _confirmDraw(tester);
      await _playRing(tester);

      santa.drawFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pump();
      expect(find.byType(DrawingNames), findsOneWidget);
      await _playRing(tester);
      expect(santa.draws, 2);
      expect(find.text(drawnMarker), findsOneWidget);
    });

    testWidgets('while a pair saves, what would conflict waits', (
      tester,
    ) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      santa.hold = Completer<void>();
      final names = strings.santaHostPairNames(
        jordan.firstName,
        alex.firstName,
      );
      await tester.tap(
        find.bySemanticsLabel(strings.santaHostRemovePair(names)),
      );
      await tester.pump();

      expect(_addPairTappable(tester), isFalse);
      expect(_enabled(tester, strings.santaHostDrawNames), isFalse);
      expect(tester.widget<TextField>(_giftField).enabled, isTrue);

      santa.hold!.complete();
      santa.hold = null;
      await tester.pumpAndSettle();
      expect(_addPairTappable(tester), isTrue);
      expect(_enabled(tester, strings.santaHostDrawNames), isTrue);
    });

    testWidgets('while the gift limit saves, Draw names still takes a tap, '
        'and draws once the limit has saved', (tester) async {
      final santa = theSwap();
      await pumpHostSetup(tester, santa);
      santa.hold = Completer<void>();
      await tester.tap(find.text(strings.santaHostGiftLimit));
      await tester.pump();
      await tester.enterText(_giftField, '25');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(tester.widget<TextField>(_giftField).enabled, isFalse);
      expect(_addPairTappable(tester), isTrue);
      expect(_enabled(tester, strings.santaHostDrawNames), isTrue);

      await _confirmDraw(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(DrawingNames), findsOneWidget);
      // The draw waits for the limit, so it locks the limit just set.
      expect(santa.draws, 0);

      santa.hold!.complete();
      santa.hold = null;
      await tester.pump();
      await tester.pump();
      expect(santa.limitsSet, [25]);
      expect(santa.draws, 1);
      expect(santa.budgetCents, 2500);
      await _playRing(tester);
      expect(find.text(drawnMarker), findsOneWidget);
    });
  });
}
