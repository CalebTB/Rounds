// bday-2, Part B: the words bday-1 held back come back (Builds 7, Done
// when 7). The heads-up push as V2BdayPush draws it; Home's heads-up
// card's line is bday-1's join's (see the part note).
import 'package:flutter_test/flutter_test.dart';

import 'wishlist_kit.dart';

void main() {
  test('the heads-up push says there is a wishlist to look at', () {
    expect(
      strings.pushBirthdayHeadsUpBody('Priya'),
      'There’s a card to sign and a wishlist to look at. Priya can’t see '
      'any of it.',
    );
  });
}
