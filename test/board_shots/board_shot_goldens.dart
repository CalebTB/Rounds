// The golden test for a list of board shots: each one rendered as iPhone,
// light and dark, at the boards' 390x844, and compared with its picture in
// test/goldens/ (docs/board-shots.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board_shot.dart';

/// One test per board of each of [shots], light and dark.
void testBoardShots(Iterable<BoardShot> shots) {
  for (final shot in shots) {
    for (final (theme, name, brightness) in [
      ('light', shot.board, Brightness.light),
      if (shot.dark case final dark?) ('dark', dark, Brightness.dark),
    ]) {
      testWidgets('$name looks as its golden', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await shot.open(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/$theme/$name.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
