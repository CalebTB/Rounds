// nudges-1 Part C: the Automatic nudges row's line, for every mix of what
// is on and every pace (V2NudgeWho, V2NudgeAuto).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/waiting/auto/auto_nudges.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_words.dart';

import '../../../support/app_harness.dart' show strings;

AutoNudges on({
  bool answers = false,
  bool payments = false,
  bool bring = false,
  AutoNudgePace pace = AutoNudgePace.everyTwoDays,
}) =>
    AutoNudges(answers: answers, payments: payments, bring: bring, pace: pace);

void main() {
  test('off, whatever its pace', () {
    expect(
      strings.autoNudgesLine(AutoNudges.off),
      'Off. Rounds can ask for you.',
    );
    expect(
      strings.autoNudgesLine(on(pace: AutoNudgePace.weekly)),
      'Off. Rounds can ask for you.',
    );
  });

  test('what is on, in the board\'s order', () {
    final lines = {
      on(answers: true): 'On. Answers, every 2 days at most.',
      on(payments: true): 'On. Payments, every 2 days at most.',
      on(bring: true): 'On. The bring list, every 2 days at most.',
      on(answers: true, payments: true):
          'On. Answers and payments, every 2 days at most.',
      on(answers: true, bring: true):
          'On. Answers and the bring list, every 2 days at most.',
      on(payments: true, bring: true):
          'On. Payments and the bring list, every 2 days at most.',
      on(answers: true, payments: true, bring: true):
          'On. Answers, payments and the bring list, every 2 days at most.',
    };
    for (final MapEntry(key: nudges, value: line) in lines.entries) {
      expect(strings.autoNudgesLine(nudges), line);
    }
  });

  test('each pace', () {
    expect(
      strings.autoNudgesLine(on(answers: true, pace: AutoNudgePace.daily)),
      'On. Answers, once a day at most.',
    );
    expect(
      strings.autoNudgesLine(on(answers: true, pace: AutoNudgePace.weekly)),
      'On. Answers, once a week at most.',
    );
  });

  test('the server\'s days are the three paces, and nothing else', () {
    expect(AutoNudgePace.ofDays(1), AutoNudgePace.daily);
    expect(AutoNudgePace.ofDays(2), AutoNudgePace.everyTwoDays);
    expect(AutoNudgePace.ofDays(7), AutoNudgePace.weekly);
    expect(() => AutoNudgePace.ofDays(3), throwsFormatException);
  });
}
