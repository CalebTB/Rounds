import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/crew_failure.dart';

void main() {
  test('each server error code is its own problem', () {
    expect(crewProblemForCode('RD002'), CrewProblem.noProfile);
    expect(crewProblemForCode('RD003'), CrewProblem.alreadyInGroup);
    expect(crewProblemForCode('RD004'), CrewProblem.codeNotFound);
    expect(crewProblemForCode('RD005'), CrewProblem.codeExpired);
    expect(crewProblemForCode('RD006'), CrewProblem.notAMember);
    expect(crewProblemForCode('RD014'), CrewProblem.tooManyCodeTries);
    expect(crewProblemForCode('23514'), CrewProblem.nameRefused);
  });

  test('anything else, not signed in included, is the server not reached', () {
    for (final code in ['RD001', '42501', '500', '', null]) {
      expect(
        crewProblemForCode(code),
        CrewProblem.unreachable,
        reason: '$code',
      );
    }
  });
}
