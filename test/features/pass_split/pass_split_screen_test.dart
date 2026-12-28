// Split the cost (V2PlusSplit and its states; plus-3, Part B): leaving
// people out, uneven shares, nobody else in, a split that failed and tried
// again, and what happens when the group or the charge changed meanwhile.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/pass_split/pass_split_failure.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import 'pass_split_kit.dart';

/// Sam on the split screen, raised from the renewal's card on Home.
Future<BoardWorld> openSplit(
  WidgetTester tester, {
  Phone phone = everydayPhone,
  double textScale = 1,
  List<TestPerson> last = const [],
}) async {
  final world = BoardWorld();
  world.groupLimits.limits = fakePlusGroupLimits;
  world.passSplits.charge(
    world.groupId,
    buyerId: sam.id,
    renewal: true,
    last: [for (final person in last) person.id],
  );
  await world.pump(tester, phone: phone, textScale: textScale);
  await tapInView(tester, passButton(strings.passSplitIt));
  expect(passSplitScreen, findsOneWidget);
  return world;
}

void main() {
  testWidgets('everyone starts in, even, with the odd cents on you', (
    tester,
  ) async {
    await openSplit(tester);
    expect(tileShare(tester, 'You'), strings.passSplitPaid(r'$3.57'));
    expect(tileShare(tester, 'Taylor'), r'$3.57');
    expect(sendLabel(tester), strings.passSplitButton(r'$24.99', 7));
  });

  testWidgets('splitting among four sends shares that add up, and closes', (
    tester,
  ) async {
    final world = await openSplit(tester);
    for (final name in ['Casey', 'Morgan', 'Taylor']) {
      await tapInView(tester, passTile(name));
    }
    expect(tileShare(tester, 'Casey'), strings.passSplitNotIn);
    expect(tileShare(tester, 'You'), strings.passSplitPaid(r'$6.27'));
    expect(tileShare(tester, 'Jordan'), r'$6.24');

    await tapInView(tester, sendButton);
    expect(world.passSplits.sent.single, {
      sam.id: 627,
      jordan.id: 624,
      alex.id: 624,
      riley.id: 624,
    });
    expect(passSplitScreen, findsNothing);
  });

  testWidgets('tapping someone twice puts them back, and you stay in', (
    tester,
  ) async {
    await openSplit(tester);
    await tapInView(tester, passTile('Jordan'));
    await tapInView(tester, passTile('Jordan'));
    await tapInView(tester, passTile('You'));
    expect(sendLabel(tester), strings.passSplitButton(r'$24.99', 7));
  });

  testWidgets('a renewal starts with last time\'s people', (tester) async {
    await openSplit(tester, last: [sam, jordan, alex]);
    expect(sendLabel(tester), strings.passSplitButton(r'$24.99', 3));
    expect(tileShare(tester, 'Riley'), strings.passSplitNotIn);
  });

  testWidgets('one amount typed evens out the rest, and is sent', (
    tester,
  ) async {
    final world = await openSplit(tester);
    await tapInView(tester, passButton(strings.passSplitChangeShares));
    await typeShare(tester, 'Taylor', '10.00');
    expect(shareCents(tester, 'You'), 254);
    expect(shareCents(tester, 'Jordan'), 249);

    await tapInView(tester, sendButton);
    final sent = world.passSplits.sent.single;
    expect(sent[taylor.id], 1000);
    expect(sent.values.reduce((a, b) => a + b), 2499);
  });

  testWidgets('Make it even goes back to the tiles', (tester) async {
    await openSplit(tester);
    await tapInView(tester, passButton(strings.passSplitChangeShares));
    await typeShare(tester, 'Taylor', '10');
    await tapInView(tester, passButton(strings.passSplitMakeEven));
    expect(tileShare(tester, 'Taylor'), r'$3.57');
  });

  testWidgets('with nobody else in there is nothing to send', (tester) async {
    final world = await openSplit(tester);
    for (final person in testPeople.skip(1)) {
      await tapInView(tester, passTile(person.firstName));
    }
    expect(sendLabel(tester), strings.passSplitPickFriend);
    await tester.tap(sendButton, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(world.passSplits.sent, isEmpty);
    expect(passSplitScreen, findsOneWidget);
    expect(find.text(strings.passSplitChangeShares), findsNothing);
  });

  testWidgets('a split that failed stays as it was, and Retry sends it', (
    tester,
  ) async {
    final world = await openSplit(tester);
    await tapInView(tester, passTile('Casey'));
    world.passSplits.splitFailure = PassSplitFailureKind.offline;
    await tapInView(tester, sendButton);
    expect(find.text(strings.passSplitFailed), findsOneWidget);
    expect(tileShare(tester, 'Casey'), strings.passSplitNotIn);

    world.passSplits.splitFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.passSplits.sent.single, hasLength(6));
    expect(passSplitScreen, findsNothing);
  });

  testWidgets('a refunded charge says it can\'t be split', (tester) async {
    final world = await openSplit(tester);
    world.passSplits.refund(world.groupId);
    await tapInView(tester, sendButton);
    expect(find.text(strings.passSplitClosed), findsOneWidget);
    expect(passSplitScreen, findsOneWidget);
  });

  testWidgets('someone who left goes from the screen, to be sent without', (
    tester,
  ) async {
    final world = await openSplit(tester);
    world.passSplits.splitFailure = PassSplitFailureKind.memberGone;
    world.crew.removeElsewhere(world.groupId, taylor.id, heard: false);
    await tapInView(tester, sendButton);
    expect(find.text(strings.passSplitMemberGone), findsOneWidget);
    expect(find.text('Taylor'), findsNothing);
    expect(sendLabel(tester), strings.passSplitButton(r'$24.99', 6));
  });

  testWidgets('Cancel leaves everything alone, but not mid-send', (
    tester,
  ) async {
    final world = await openSplit(tester);
    final hold = world.passSplits.hold = Completer<void>();
    await tester.tap(sendButton);
    await tester.pump();
    await tester.tap(find.text(strings.topBarCancel).last);
    await tester.pump(const Duration(seconds: 1));
    expect(passSplitScreen, findsOneWidget);

    world.passSplits.splitFailure = PassSplitFailureKind.refused;
    hold.complete();
    world.passSplits.hold = null;
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.topBarCancel).last);
    await tester.pumpAndSettle();
    expect(passSplitScreen, findsNothing);
    expect(world.passSplits.sent, isEmpty);
    expect(passButton(strings.passSplitIt), findsOneWidget);
  });

  testWidgets('with Reduce Motion on it opens, swaps and closes', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = await openSplit(tester);
    await tapInView(tester, passButton(strings.passSplitChangeShares));
    await typeShare(tester, 'Taylor', '10');
    await tapInView(tester, sendButton);
    expect(world.passSplits.sent, hasLength(1));
    expect(passSplitScreen, findsNothing);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('holds on a ${phone.name} at $scale text', (tester) async {
        final world = await openSplit(tester, phone: phone, textScale: scale);
        await tapInView(tester, passTile('Casey'));
        await tapInView(tester, passButton(strings.passSplitChangeShares));
        await typeShare(tester, 'Taylor', '1000');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        world.passSplits.splitFailure = PassSplitFailureKind.refused;
        await tester.tap(sendButton);
        await tester.pumpAndSettle();
        expect(find.byType(AppTopBar), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
