// Rounds+ piece 3 · Splitting the cost: a renewal's card on Home, and the
// split screen it opens, with everyone in, two left out, one amount
// changed, nobody else in, a split that failed, and at the largest text.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/pass_split/pass_split_failure.dart';

import '../features/pass_split/pass_split_kit.dart';
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;

/// V2PlusSplitLarge's phone: 375x667, a 20 pt status bar and no home
/// indicator.
const _smallPhone = Phone(
  'phone 375x667',
  Size(375, 667),
  FakeViewPadding(top: 20),
);

/// Sam's Home on the day The Usuals' Rounds+ renewed, with all seven having
/// shared it last time.
Future<BoardWorld> _renewed(
  WidgetTester tester, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final world = BoardWorld();
  world.groupLimits.limits = fakePlusGroupLimits;
  world.passSplits.charge(
    world.groupId,
    buyerId: sam.id,
    renewal: true,
    last: [for (final person in testPeople) person.id],
  );
  await world.pump(tester, phone: phone, textScale: textScale);
  return world;
}

/// The split screen, raised from the card, with everyone but [out] in.
Future<BoardWorld> _split(
  WidgetTester tester, {
  List<TestPerson> out = const [],
}) async {
  final world = await _renewed(tester);
  await tapInView(tester, passButton(strings.passSplitIt));
  for (final person in out) {
    await tapInView(tester, passTile(person.firstName));
  }
  await still(tester);
  return world;
}

final plus3SplitShots = [
  BoardShot(
    board: 'V2PlusRenewAsk',
    dark: 'DarkV2PlusRenewAsk',
    open: _renewed,
  ),
  BoardShot(board: 'V2PlusSplit', dark: 'DarkV2PlusSplit', open: _split),
  BoardShot(
    board: 'V2PlusSplitLeftOut',
    dark: 'DarkV2PlusSplitLeftOut',
    open: (tester) => _split(tester, out: [casey, morgan]),
  ),
  BoardShot(
    board: 'V2PlusSplitUneven',
    dark: 'DarkV2PlusSplitUneven',
    open: (tester) async {
      await _split(tester);
      await tapInView(tester, passButton(strings.passSplitChangeShares));
      // Still being typed, as the board draws it.
      await typeShare(tester, 'Taylor', '10.00');
    },
  ),
  BoardShot(
    board: 'V2PlusSplitOne',
    dark: 'DarkV2PlusSplitOne',
    open: (tester) => _split(tester, out: testPeople.skip(1).toList()),
  ),
  BoardShot(
    board: 'V2PlusSplitFailed',
    dark: 'DarkV2PlusSplitFailed',
    open: (tester) async {
      final world = await _split(tester);
      world.passSplits.splitFailure = PassSplitFailureKind.offline;
      await tapInView(tester, sendButton);
      await still(tester);
    },
  ),
  BoardShot(
    board: 'V2PlusSplitLarge',
    dark: 'DarkV2PlusSplitLarge',
    open: (tester) async {
      await _renewed(tester, phone: _smallPhone, textScale: largestTextScale);
      await tapInView(tester, passButton(strings.passSplitIt));
      await still(tester);
    },
  ),
];
