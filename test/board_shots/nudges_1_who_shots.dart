// Nudges piece 1 · Who hasn't: the host's event page with Waiting on 4,
// Who hasn't with its three lists, Automatic nudges and Nudge all, the
// same lists once Nudge all was pressed today, reopened, and the Automatic
// nudges sheet turned on.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/waiting/auto/auto_nudges.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_row.dart';
import 'package:rounds/features/waiting/waiting_button.dart';

import '../features/event/event_test_kit.dart' show noonInCentral;
import '../features/waiting/waiting_kit.dart';
import 'board_shot.dart';
import 'event_board.dart';

final _jordan = testPeople[1];

/// Friendsgiving as Jordan, its host, waiting on 4 (V2NudgeEvent).
Future<FriendsgivingBoard> _hosting(
  WidgetTester tester, {
  DateTime? nudgedAt,
}) async {
  final board = FriendsgivingBoard(me: _jordan);
  board.waiting.put(board.id, friendsgivingWaiting(nudgedAt: nudgedAt));
  await board.open(tester);
  return board;
}

Future<void> _nudgeEvent(WidgetTester tester) => _hosting(tester);

/// Who hasn't, opened from Waiting on 4 (V2NudgeWho).
Future<void> _openWho(WidgetTester tester, {DateTime? nudgedAt}) async {
  await _hosting(tester, nudgedAt: nudgedAt);
  await tester.tap(find.byType(WaitingButton));
  await tester.pumpAndSettle();
}

Future<void> _nudgeWho(WidgetTester tester) => _openWho(tester);

/// Who hasn't reopened an hour after Nudge all (V2NudgeSent).
Future<void> _nudgeSent(WidgetTester tester) => _openWho(
  tester,
  nudgedAt: noonInCentral.subtract(const Duration(hours: 1)),
);

/// Who hasn't with automatic nudges on for answers and payments, every 2
/// days, and their sheet open from its row (V2NudgeAuto).
Future<void> _nudgeAuto(WidgetTester tester) async {
  final board = FriendsgivingBoard(me: _jordan);
  board.waiting.put(board.id, friendsgivingWaiting());
  board.autoNudges.events[board.id] = const AutoNudges(
    answers: true,
    payments: true,
    bring: false,
    pace: AutoNudgePace.everyTwoDays,
  );
  await board.open(tester);
  await tester.tap(find.byType(WaitingButton));
  await tester.pumpAndSettle();
  final row = find.byType(AutoNudgesRow);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

final nudges1WhoShots = [
  BoardShot(board: 'V2NudgeEvent', dark: 'DarkV2NudgeEvent', open: _nudgeEvent),
  BoardShot(board: 'V2NudgeWho', dark: 'DarkV2NudgeWho', open: _nudgeWho),
  BoardShot(board: 'V2NudgeSent', dark: 'DarkV2NudgeSent', open: _nudgeSent),
  BoardShot(board: 'V2NudgeAuto', dark: 'DarkV2NudgeAuto', open: _nudgeAuto),
];
