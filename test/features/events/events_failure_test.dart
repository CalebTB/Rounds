import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/events/events_failure.dart';

void main() {
  test('each server error code is its own problem', () {
    expect(eventsProblemForCode('RD006'), EventsProblem.notAMember);
    expect(eventsProblemForCode('RD007'), EventsProblem.notFound);
    expect(eventsProblemForCode('42501'), EventsProblem.notFound);
    expect(eventsProblemForCode('RD008'), EventsProblem.idTaken);
    expect(eventsProblemForCode('23514'), EventsProblem.refused);
  });

  test('not signed in is notFound, as signed out\'s 42501 is', () {
    expect(eventsProblemForCode('RD001'), EventsProblem.notFound);
  });

  test('anything else is the server not reached, an HTTP status in place '
      'of a code included', () {
    for (final code in ['RD002', 'PGRST116', '401', '403', '500', '', null]) {
      expect(
        eventsProblemForCode(code),
        EventsProblem.unreachable,
        reason: '$code',
      );
    }
  });
}
