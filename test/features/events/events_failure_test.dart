import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/events/events_failure.dart';

void main() {
  test('each server error code is its own problem', () {
    expect(eventsProblemForCode('RD006'), EventsProblem.notAMember);
    expect(eventsProblemForCode('RD007'), EventsProblem.notFound);
    expect(eventsProblemForCode('42501'), EventsProblem.notFound);
    expect(eventsProblemForCode('23514'), EventsProblem.refused);
  });

  test('anything else, not signed in included, is the server not reached', () {
    for (final code in ['RD001', 'RD002', 'PGRST116', '500', '', null]) {
      expect(
        eventsProblemForCode(code),
        EventsProblem.unreachable,
        reason: '$code',
      );
    }
  });
}
