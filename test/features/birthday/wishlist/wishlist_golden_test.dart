// bday-2, Part B: a friend's wishlist as V2BdayWish draws it, your
// wishlist as V2BdayWishMine's section draws it, and the plan's Wishlist
// row as V2BdayPlan's, light and dark, as iPhone draws them, at the usual
// text size and the largest on a small phone. The join makes the board
// shots with the tab bar (bday-1 Decided 17, bday-2 Decided 8). Made and
// checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/wishlist/wishlist_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wishlist_screen.dart';
import 'package:rounds/features/birthday/wishlist/wishlist_row.dart';
import 'package:rounds/features/birthday/wishlist/yours/your_wishlist.dart';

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
      final width = textScale == 1 ? 390.0 : 320.0;

      testWidgets('bday_wish$size ($theme) looks as its golden', (
        tester,
      ) async {
        await pumpWishlist(
          tester,
          wishlists: boardsFake(),
          brightness: brightness,
          width: width,
          textScale: textScale,
        );
        await expectLater(
          find.byType(FriendWishlistScreen),
          matchesGoldenFile('goldens/$theme/bday_wish$size.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets('bday_wish_mine$size ($theme) looks as its golden', (
        tester,
      ) async {
        await pumpYourWishlist(
          tester,
          wishlists: boardsFake(),
          brightness: brightness,
          width: width,
          textScale: textScale,
        );
        await expectLater(
          find.byType(YourWishlist),
          matchesGoldenFile('goldens/$theme/bday_wish_mine$size.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets('bday_wish_row$size ($theme) looks as its golden', (
        tester,
      ) async {
        await pumpWishlist(
          tester,
          wishlists: boardsFake(),
          at: planPath,
          brightness: brightness,
          width: width,
          textScale: textScale,
        );
        await expectLater(
          find.byType(WishlistRow),
          matchesGoldenFile('goldens/$theme/bday_wish_row$size.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
