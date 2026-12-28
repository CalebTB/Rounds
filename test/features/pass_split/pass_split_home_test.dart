// A renewal's card on Home (V2PlusRenewAsk; Motion 71; plus-3, Part B): who
// sees it, Split it, Not this time, and how it leaves.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/pass_split/pass_split_card.dart';
import 'package:rounds/features/pass_split/pass_split_failure.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import 'pass_split_kit.dart';

Finder get card => find.byType(PassSplitCard);

BoardWorld renewed({DateTime? chargedAt}) {
  final world = BoardWorld();
  world.groupLimits.limits = fakePlusGroupLimits;
  world.passSplits.charge(
    world.groupId,
    buyerId: sam.id,
    renewal: true,
    chargedAt: chargedAt,
    last: [sam.id, jordan.id, alex.id],
    lastCount: 4,
  );
  return world;
}

double cardLeft(WidgetTester tester) => tester.getTopLeft(card).dx;
double comingUp(WidgetTester tester) =>
    tester.getTopLeft(find.text(strings.homeComingUp)).dy;

void main() {
  testWidgets('says what Apple charged and how many shared it last time', (
    tester,
  ) async {
    await renewed().pump(tester);
    expect(card, findsOneWidget);
    expect(find.bySemanticsLabel(strings.passSplitRenewedToday), findsOne);
    expect(find.text(strings.passSplitAgainTitle), findsOneWidget);
    expect(
      find.text(strings.passSplitChargedAgain(r'$24.99', 4)),
      findsOneWidget,
    );
  });

  testWidgets('says yesterday by the phone\'s own days', (tester) async {
    // 11 PM on Friday in Central, which is Saturday in UTC.
    await renewed(chargedAt: DateTime.utc(2026, 11, 28, 5)).pump(tester);
    expect(find.bySemanticsLabel(strings.passSplitRenewedYesterday), findsOne);
  });

  testWidgets('Not this time slides it off, folds its room and closes the '
      'ask', (tester) async {
    final world = renewed();
    await world.pump(tester);
    final left = cardLeft(tester);
    final under = comingUp(tester);
    await tester.tap(passButton(strings.passSplitNotThisTime));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(cardLeft(tester), lessThan(left));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(comingUp(tester), lessThan(under));
    expect(world.passSplits.closed, hasLength(1));
  });

  testWidgets('a Not this time that fails brings it back, and Retry closes '
      'it', (tester) async {
    final world = renewed();
    await world.pump(tester);
    final left = cardLeft(tester);
    world.passSplits.failure = PassSplitFailureKind.offline;
    await tester.tap(passButton(strings.passSplitNotThisTime));
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    expect(cardLeft(tester), left);
    expect(find.text(strings.passSplitCloseFailed), findsOneWidget);

    world.passSplits.failure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(world.passSplits.closed, hasLength(1));
  });

  testWidgets('with Reduce Motion on nothing slides', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await renewed().pump(tester);
    final left = cardLeft(tester);
    await tester.tap(passButton(strings.passSplitNotThisTime));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    if (card.evaluate().isNotEmpty) expect(cardLeft(tester), left);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets('split, it waits for the screen to be down, then folds', (
    tester,
  ) async {
    final world = renewed();
    await world.pump(tester);
    final under = comingUp(tester);
    await tester.tap(passButton(strings.passSplitIt));
    await tester.pumpAndSettle();
    await tester.tap(sendButton);
    await tester.pump();
    while (passSplitScreen.evaluate().isNotEmpty) {
      expect(find.byType(PassSplitCard, skipOffstage: false), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(card, findsOneWidget);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(comingUp(tester), lessThan(under));
    expect(world.passSplits.sent.single, hasLength(3));
    expect(world.passSplits.closed, isEmpty);
  });

  testWidgets('the next renewal asks again, once', (tester) async {
    final world = renewed();
    await world.pump(tester);
    await tester.tap(passButton(strings.passSplitNotThisTime));
    await tester.pumpAndSettle();

    // Rounds comes back to the front after Apple charged again.
    world.passSplits.charge(world.groupId, buyerId: sam.id, renewal: true);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    expect(find.text(strings.passSplitCharged(r'$24.99')), findsOneWidget);
  });

  testWidgets('a first charge isn\'t asked about on Home', (tester) async {
    final world = BoardWorld();
    world.groupLimits.limits = fakePlusGroupLimits;
    world.passSplits.charge(world.groupId, buyerId: sam.id);
    await world.pump(tester);
    expect(card, findsNothing);
  });

  testWidgets('a group without Rounds+ has no card, and its limits aren\'t '
      'read for one', (tester) async {
    final world = BoardWorld();
    await world.pump(tester);
    expect(card, findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(world.groupLimits.reads, isEmpty);
    expect(world.groupLimits.listening, 0);
  });

  testWidgets('another group\'s renewal shows only on that group\'s Home', (
    tester,
  ) async {
    final world = BoardWorld(moreGroups: true);
    world.groupLimits.limits = fakePlusGroupLimits;
    world.passSplits.charge(world.workFriends!, buyerId: sam.id, renewal: true);
    await world.pump(tester, withGroups: true);
    expect(card, findsNothing);
  });

  testWidgets('a slow answer doesn\'t hold the card up', (tester) async {
    final world = renewed();
    await world.pump(tester);
    final hold = world.passSplits.hold = Completer<void>();
    await tester.tap(passButton(strings.passSplitNotThisTime));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(world.passSplits.closed, hasLength(1));
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('holds on a ${phone.name} at the largest text', (tester) async {
      await renewed().pump(tester, phone: phone, textScale: largestTextScale);
      expect(card, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
