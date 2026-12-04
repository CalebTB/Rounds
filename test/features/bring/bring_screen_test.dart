// The bring list screen (MvpBring, MvpBringHost, MvpBringMine): its lines,
// its tiles' looks and taps, claiming, undoing and removing, and what a
// turned-away change says.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/bring_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/screen/bring_add_tile.dart';
import 'package:rounds/features/bring/widgets/bring_tile_look.dart';

import '../../support/app_harness.dart';
import 'bring_screen_kit.dart';

void main() {
  /// Turkey Jordan claims, then Rolls and Drinks still open, Drinks added
  /// by [me].
  BringWorld listFor(TestPerson me) {
    final world = BringWorld(me);
    world.bring
      ..put('Turkey', by: sam, claimedBy: jordan)
      ..put('Rolls', by: sam)
      ..put('Drinks', by: me);
    return world;
  }

  group('a friend', () {
    testWidgets('sees the list, the count and the note', (tester) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);

      expect(topBarText('Friendsgiving'), findsOneWidget);
      expect(onBring(find.text(strings.bringTitle)), findsOneWidget);
      expect(onBring(find.text(strings.bringLine(1, 3))), findsOneWidget);
      expect(onBring(find.text(strings.bringFoot)), findsOneWidget);
      expect(tabBarLabel(strings.tabEvents), findsOneWidget);
      // Open things first, then what friends claim.
      expect(tileLabels(tester), ['Rolls', 'Drinks', 'Turkey']);
      expect(tileFor(tester, 'Rolls').look, BringTileLook.claimable);
      final turkey = tileFor(tester, 'Turkey');
      expect(turkey.look, BringTileLook.friends);
      expect(turkey.name, jordan.firstName);
      expect(turkey.face?.name, jordan.firstName);
      expect(turkey.onClaim, isNull);
      expect(onBring(find.byType(AppAddTile)), findsOneWidget);
    });

    testWidgets('can remove only what they added that is still open', (
      tester,
    ) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);

      expect(tileFor(tester, 'Drinks').onRemove, isNotNull);
      expect(tileFor(tester, 'Rolls').onRemove, isNull);
      expect(tileFor(tester, 'Turkey').onRemove, isNull);

      tileFor(tester, 'Drinks').onRemove!();
      await tester.pumpAndSettle();
      expect(tileLabels(tester), ['Rolls', 'Turkey']);
      expect(world.bring.slots.map((s) => s.label), ['Turkey', 'Rolls']);
      expect(onBring(find.text(strings.bringLine(1, 2))), findsOneWidget);
    });

    testWidgets('claims one thing, and the line and note follow', (
      tester,
    ) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);

      tileFor(tester, 'Rolls').onClaim!();
      await tester.pumpAndSettle();

      expect(world.bring.slot('Rolls').claimedBy, alex.id);
      expect(
        onBring(find.text(strings.bringLineMine(2, 3, 'Rolls'))),
        findsOneWidget,
      );
      expect(onBring(find.text(strings.bringFootMine)), findsOneWidget);
      final rolls = tileFor(tester, 'Rolls');
      expect(rolls.look, BringTileLook.yours);
      expect(rolls.name, strings.bringYou);
      expect(rolls.face?.name, alex.firstName);
      expect(rolls.onUndo, isNotNull);
      // Tiles keep their places when you claim.
      expect(tileLabels(tester), ['Rolls', 'Drinks', 'Turkey']);
      expect(tileFor(tester, 'Drinks').look, BringTileLook.stillOpen);
      expect(tileFor(tester, 'Drinks').onClaim, isNull);

      tileFor(tester, 'Rolls').onUndo!();
      await tester.pumpAndSettle();
      expect(world.bring.slot('Rolls').claimedBy, isNull);
      expect(onBring(find.text(strings.bringLine(1, 3))), findsOneWidget);
      expect(tileFor(tester, 'Drinks').look, BringTileLook.claimable);
    });

    testWidgets('is told who claimed it first', (tester) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);
      world.bring.claimAs('Rolls', riley);

      tileFor(tester, 'Rolls').onClaim!();
      await showToast(tester);

      expect(find.text(strings.bringTakenBy(riley.firstName)), findsOneWidget);
      final rolls = tileFor(tester, 'Rolls');
      expect(rolls.look, BringTileLook.friends);
      expect(rolls.name, riley.firstName);
      expect(find.text(strings.toastRetry), findsNothing);
    });

    testWidgets('a claim that could not be saved goes back, with Retry', (
      tester,
    ) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);
      world.bring.failNext = const BringFailure(BringProblem.unreachable);

      tileFor(tester, 'Rolls').onClaim!();
      await tester.pumpAndSettle();

      expect(find.text(strings.bringCouldntSave), findsOneWidget);
      expect(tileFor(tester, 'Rolls').look, BringTileLook.claimable);

      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.bring.slot('Rolls').claimedBy, alex.id);
      expect(tileFor(tester, 'Rolls').look, BringTileLook.yours);
    });

    testWidgets('each problem has its words', (tester) async {
      final said = {
        BringProblem.alreadyClaimed: strings.bringAlreadyClaimed,
        BringProblem.off: strings.bringOff,
        BringProblem.cancelled: strings.bringCancelled,
        BringProblem.notFound: strings.bringGone,
        BringProblem.notYours: strings.bringNotYours,
        BringProblem.refused: strings.bringCouldntSave,
      };
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);
      for (final entry in said.entries) {
        world.bring.failNext = BringFailure(entry.key);
        tileFor(tester, 'Drinks').onRemove!();
        await showToast(tester);
        expect(find.text(entry.value), findsOneWidget, reason: '${entry.key}');
        // Lets the toast go before the next.
        await tester.pump(const Duration(seconds: ToastTiming.actionSeconds));
        await tester.pumpAndSettle();
      }
    });
  });

  group('the host', () {
    testWidgets('sees the host line and can remove anything', (tester) async {
      final world = listFor(sam);
      await world.pump(tester);
      await world.open(tester);

      expect(onBring(find.text(strings.bringLineHost(1, 3))), findsOneWidget);
      expect(onBring(find.text(strings.bringFootHost)), findsOneWidget);
      for (final label in ['Turkey', 'Rolls', 'Drinks']) {
        expect(tileFor(tester, label).onRemove, isNotNull, reason: label);
      }

      tileFor(tester, 'Rolls').onRemove!();
      await tester.pumpAndSettle();
      expect(tileLabels(tester), ['Drinks', 'Turkey']);
      expect(find.text(strings.bringRemoveTitle('Rolls')), findsNothing);
    });

    testWidgets('asks first before removing what a friend claimed', (
      tester,
    ) async {
      final world = listFor(sam);
      await world.pump(tester);
      await world.open(tester);

      tileFor(tester, 'Turkey').onRemove!();
      await tester.pumpAndSettle();
      expect(find.text(strings.bringRemoveTitle('Turkey')), findsOneWidget);
      expect(
        find.text(strings.bringRemoveBody(jordan.firstName)),
        findsOneWidget,
      );

      await tester.tap(find.text(strings.bringRemoveKeep));
      await tester.pumpAndSettle();
      expect(tileLabels(tester), contains('Turkey'));
      expect(world.bring.slots.length, 3);

      tileFor(tester, 'Turkey').onRemove!();
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.bringRemoveConfirm));
      await tester.pumpAndSettle();
      expect(tileLabels(tester), isNot(contains('Turkey')));
      expect(world.bring.slots.map((s) => s.label), ['Rolls', 'Drinks']);
    });

    testWidgets('hosting and bringing something shows the host note', (
      tester,
    ) async {
      final world = listFor(sam);
      world.bring.claimAs('Rolls', sam);
      await world.pump(tester);
      await world.open(tester);

      expect(
        onBring(find.text(strings.bringLineMine(2, 3, 'Rolls'))),
        findsOneWidget,
      );
      expect(onBring(find.text(strings.bringFootHost)), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('a list that cannot be read says so, with Try again', (
      tester,
    ) async {
      final world = listFor(alex);
      world.bring.loadFailure = const BringFailure(BringProblem.unreachable);
      await world.pump(tester);
      await world.open(tester);
      expect(onBring(find.text(strings.bringLoadFailedTitle)), findsOneWidget);

      world.bring.loadFailure = null;
      await tester.tap(onBring(find.text(strings.errorStateTryAgain)));
      await tester.pumpAndSettle();
      expect(onBring(find.text(strings.bringLine(1, 3))), findsOneWidget);
    });

    testWidgets('a list switched off offers the way back', (tester) async {
      final world = listFor(alex);
      world.bring.loadFailure = const BringFailure(BringProblem.off);
      await world.pump(tester);
      await world.open(tester);
      expect(onBring(find.text(strings.bringOffTitle)), findsOneWidget);
      expect(
        onBring(find.text(strings.eventNotFoundBack('Friendsgiving'))),
        findsOneWidget,
      );
    });

    testWidgets('a pull down that fails keeps what shows', (tester) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);
      world.bring.loadFailure = const BringFailure(BringProblem.unreachable);
      await tester.fling(
        onBring(find.byType(Scrollable)).first,
        const Offset(0, 500),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.refreshFailed), findsOneWidget);
      expect(tileLabels(tester), ['Rolls', 'Drinks', 'Turkey']);
    });

    testWidgets('a pull down shows what friends changed', (tester) async {
      final world = listFor(alex);
      await world.pump(tester);
      await world.open(tester);
      world.bring.claimAs('Rolls', riley);
      await tester.fling(
        onBring(find.byType(Scrollable)).first,
        const Offset(0, 500),
        1000,
      );
      await tester.pumpAndSettle();
      expect(onBring(find.text(strings.bringLine(2, 3))), findsOneWidget);
    });

    testWidgets('a full list has no Add tile', (tester) async {
      final world = listFor(alex);
      world.event.limits.bring = const BringLimits(
        labelMaxLength: 40,
        maxPerEvent: 3,
      );
      await world.pump(tester);
      await world.open(tester);
      expect(onBring(find.byType(BringAddTile)), findsNothing);
    });
  });
}
