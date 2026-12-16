// Chat piece 4, Part C: the line for a thing made from a message is
// written once; a line already there counts as written; the server not
// reached is tried again, within its 10 minutes; any other refusal gives up.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';

import 'forms_kit.dart';

Future<bool> _mark(MarkedLines lines, {void Function(Future<bool>)? then}) =>
    markerOver(lines).mark(
      messageId: 'message-1',
      made: ChatMade.event,
      madeId: 'event-1',
      onRetrying: then,
    );

void main() {
  test('written at the first try', () async {
    final lines = MarkedLines();
    expect(await _mark(lines), isTrue);
    expect(lines.marks, hasLength(1));
  });

  test('a line already there counts as written', () async {
    final lines = MarkedLines()..failures.add(ChatPlanProblem.alreadyMarked);
    expect(await _mark(lines), isTrue);
  });

  test('another refusal gives up at once', () async {
    final lines = MarkedLines()..failures.add(ChatPlanProblem.madeNotFound);
    Future<bool>? retried;
    expect(await _mark(lines, then: (r) => retried = r), isFalse);
    expect(retried, isNull);
    expect(lines.marks, isEmpty);
  });

  test('the server not reached is tried again', () async {
    final lines = MarkedLines()
      ..failures.addAll([
        ChatPlanProblem.unreachable,
        ChatPlanProblem.unreachable,
      ]);
    Future<bool>? retried;
    expect(await _mark(lines, then: (r) => retried = r), isFalse);
    expect(await retried, isTrue);
    expect(lines.marks, hasLength(1));
  });

  test('it gives up once its tries run out', () async {
    final lines = MarkedLines()
      ..failures.addAll(List.filled(3, ChatPlanProblem.unreachable));
    Future<bool>? retried;
    expect(await _mark(lines, then: (r) => retried = r), isFalse);
    expect(await retried, isFalse);
    expect(lines.marks, isEmpty);
  });

  test('its tries end inside the server\'s 10 minutes', () {
    final total = MadeLineTiming.retryAfter.fold(
      Duration.zero,
      (sum, wait) => sum + wait,
    );
    expect(total, lessThan(const Duration(minutes: 10)));
  });
}
