// bday-3, Part C: a friend's wishlist with the Stand mixer as the group's
// chip-in, as V2BdayWish draws it, light and dark, as iPhone draws it, at
// the usual text size and the largest on a small phone. The join makes the
// board shot with the tab bar. Made and checked on Linux only, like the
// board shots:
//   flutter test --update-goldens test/features/birthday/wishlist/wish_chip_in_mark_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wishlist_screen.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_wishlist_repository.dart';
import '../../../support/real_font.dart';
import 'wishlist_kit.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  for (final (theme, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
      testWidgets('bday_wish_chip_in$size ($theme) looks as its golden', (
        tester,
      ) async {
        await pumpWishlist(
          tester,
          wishlists: FakeWishlistRepository.withChipIn(
            caller: () => BdayPeople.caleb,
          ),
          brightness: brightness,
          width: textScale == 1 ? 390.0 : 320.0,
          textScale: textScale,
        );
        await expectLater(
          find.byType(FriendWishlistScreen),
          matchesGoldenFile('goldens/$theme/bday_wish_chip_in$size.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
