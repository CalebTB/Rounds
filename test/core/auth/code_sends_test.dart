// The phone's own record of when each code went out, timed by decision 7:
// a code lasts 10 minutes, and another can be asked for after 60 seconds.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/code_sends.dart';
import 'package:rounds/core/theme/timing.dart';

import '../../support/fake_clock.dart';

const riley = 'riley@example.com';

void main() {
  late FakeClock clock;
  late CodeSends sends;

  setUp(() {
    clock = FakeClock(testToday);
    sends = CodeSends(clock);
  });

  void wait(Duration time) => clock.current = clock.current.add(time);

  test('the timings are decision 7\'s and 8\'s', () {
    expect(SignInTiming.codeLasts, const Duration(minutes: 10));
    expect(SignInTiming.resendAfter, const Duration(seconds: 60));
    expect(SignInTiming.tooManyTriesWait, const Duration(minutes: 2));
  });

  test('an address no code went to can be sent one, and has none live', () {
    expect(sends.resendWait(riley), isNull);
    expect(sends.expired(riley), isTrue);
  });

  test('another code waits out the rest of the minute', () {
    sends.sent(riley);
    expect(sends.resendWait(riley), SignInTiming.resendAfter);

    wait(const Duration(seconds: 45));
    expect(sends.resendWait(riley), const Duration(seconds: 15));

    wait(const Duration(seconds: 15));
    expect(sends.resendWait(riley), isNull);
  });

  test('a code lasts 10 minutes from when it was sent', () {
    sends.sent(riley);
    wait(SignInTiming.codeLasts - const Duration(milliseconds: 1));
    expect(sends.expired(riley), isFalse);

    wait(const Duration(milliseconds: 1));
    expect(sends.expired(riley), isTrue);
  });

  test('a new code starts its own 10 minutes', () {
    sends.sent(riley);
    wait(const Duration(minutes: 9));
    sends.sent(riley);
    wait(const Duration(minutes: 9));

    expect(sends.expired(riley), isFalse);
  });

  test('each address keeps its own time', () {
    sends.sent(riley);
    expect(sends.resendWait('jordan@example.com'), isNull);
  });
}
