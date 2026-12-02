// Remove and Leave in the boards' own words (MvpManageRemove,
// MvpManageLeave): Sprint 10 puts back the sentence about what is owed.
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

void main() {
  test('Remove says what Tess owes or is owed stays on the books', () {
    expect(
      strings.manageRemoveMessage('Tess', 'The Usuals'),
      allOf(
        startsWith('Tess loses The Usuals'),
        endsWith(
          'events and chats right away and can only come back with a new '
          'invite. Anything Tess owes or is owed stays on the books until '
          'it’s settled.',
        ),
      ),
    );
  });

  test('Leave says what you owe or are owed stays on the books', () {
    expect(
      strings.manageLeaveMessage,
      'You lose its events and chats right away and can only come back with '
      'a new invite. Anything you owe or are owed stays on the books until '
      'it’s settled.',
    );
  });
}
