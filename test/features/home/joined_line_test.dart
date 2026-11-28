import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/joined_line.dart';

import '../../support/app_harness.dart' show strings;

void main() {
  test('names one, two and three friends, as MvpHomeNewJoined does', () {
    expect(joinedLine(strings, ['Sam']), 'Sam is in.');
    expect(joinedLine(strings, ['Priya', 'Sam']), 'Priya and Sam are in.');
    expect(
      joinedLine(strings, ['Priya', 'Sam', 'Jordan']),
      'Priya, Sam and Jordan are in.',
    );
  });

  test('past three, names the first three in join order and counts the '
      'rest', () {
    expect(
      joinedLine(strings, ['Priya', 'Sam', 'Jordan', 'Alex']),
      'Priya, Sam, Jordan and 1 more are in.',
    );
    expect(
      joinedLine(strings, ['Priya', 'Sam', 'Jordan', 'Alex', 'Riley', 'Casey']),
      'Priya, Sam, Jordan and 3 more are in.',
    );
  });

  test('has nothing to say before anyone joins', () {
    expect(() => joinedLine(strings, []), throwsArgumentError);
  });
}
