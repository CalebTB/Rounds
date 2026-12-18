// bday-1, Part C: Sign the group card as V2BdayCard and V2BdayCardSigned
// draw it, light and dark, as iPhone draws it, at the usual text size and
// the largest on a small phone. The join makes the board shots with the tab
// bar (Decided 17). Made and checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/birthday_sign_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/sign/birthday_sign_screen.dart';

import '../../support/real_font.dart';
import 'sign_kit.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  for (final (state, fake) in [
    ('birthday_sign', unsignedFake),
    ('birthday_sign_signed', signedFake),
  ]) {
    for (final (theme, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
        final name = '$state$size';
        testWidgets('$name ($theme) looks as its golden', (tester) async {
          await pumpSign(
            tester,
            birthdays: fake(beforeTheDay),
            brightness: brightness,
            width: textScale == 1 ? 390 : 320,
            textScale: textScale,
          );
          await expectLater(
            find.byType(BirthdaySignScreen),
            matchesGoldenFile('goldens/$theme/$name.png'),
          );
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }
}
