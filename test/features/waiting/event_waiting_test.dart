// Who hasn't's model (nudges-1, Part B): whether Nudge all was pressed in
// the last 24 hours, and how many people it reached, each counted once;
// and the failures a server code means.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/waiting/event_waiting.dart';
import 'package:rounds/features/waiting/waiting_ask.dart';
import 'package:rounds/features/waiting/waiting_failure.dart';
import 'package:rounds/features/waiting/waiting_person.dart';

final now = DateTime.utc(2026, 11, 28, 18);

void main() {
  group('Nudge all', () {
    test('was pressed while it comes back after now', () {
      expect(const EventWaiting().nudgedAllBy(now), isFalse);
      expect(
        EventWaiting(
          nudgeAllBackAt: now.add(const Duration(minutes: 1)),
        ).nudgedAllBy(now),
        isTrue,
      );
      expect(EventWaiting(nudgeAllBackAt: now).nudgedAllBy(now), isFalse);
    });

    test('reached each person nudged since it was pressed, once, even on '
        'two lists', () {
      final pressed = now.subtract(const Duration(hours: 1));
      final before = pressed.subtract(const Duration(minutes: 1));
      final waiting = EventWaiting(
        answer: [WaitingPerson(id: 'alex', name: 'Alex', nudgedAt: pressed)],
        pay: [
          WaitingPerson(id: 'sam', name: 'Sam', nudgedAt: pressed),
          WaitingPerson(id: 'morgan', name: 'Morgan', nudgedAt: before),
        ],
        bring: [
          WaitingPerson(id: 'sam', name: 'Sam', nudgedAt: pressed),
          const WaitingPerson(id: 'taylor', name: 'Taylor'),
        ],
        peopleCount: 4,
        nudgeAllBackAt: pressed.add(const Duration(hours: 24)),
      );
      expect(waiting.nudgedCount, 2);
      expect(waiting.listOf(WaitingAsk.bring), waiting.bring);
      expect(const EventWaiting().nudgedCount, 0);
    });
  });

  test('the asks are named as the server names them', () {
    expect(
      [for (final ask in WaitingAsk.values) ask.wire],
      ['answer', 'pay', 'bring'],
    );
  });

  test('each server code is its failure; only RD016 reads its detail', () {
    WaitingFailure from(String? code, [String? detail]) =>
        WaitingFailure.fromServer(code, detail);
    expect(from('RD016').problem, WaitingProblem.tooSoon);
    expect(
      from('RD016', '2026-11-29T17:00:00+00:00').backAt,
      DateTime.utc(2026, 11, 29, 17),
    );
    expect(from('RD016', 'soon').backAt, isNull);
    expect(from('RD017', '2026-11-29T17:00:00Z').backAt, isNull);
    expect(from('RD017').problem, WaitingProblem.nothingToNudge);
    expect(from('RD007').problem, WaitingProblem.notFound);
    expect(from('RD001').problem, WaitingProblem.notFound);
    expect(from('42501').problem, WaitingProblem.refused);
    expect(from('PGRST202').problem, WaitingProblem.unreachable);
    expect(from(null).problem, WaitingProblem.unreachable);
  });
}
