// The golden test for a list of board shots: each one rendered as iPhone,
// light and dark, at the boards' 390x844, and compared with its picture in
// test/goldens/ (docs/board-shots.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board_shot.dart';
import 'theme_shots.dart';

/// One test per board of each of [shots], light and dark.
void testBoardShots(Iterable<BoardShot> shots) {
  for (final shot in shots) {
    _testGolden('light/${shot.board}', Brightness.light, shot.open);
    if (shot.dark case final dark?) {
      _testGolden('dark/$dark', Brightness.dark, shot.open);
    }
  }
}

/// One test per screen in a theme of each of [shots], light and dark.
void testThemeShots(Iterable<ThemeShot> shots) {
  for (final shot in shots) {
    for (final side in Brightness.values) {
      _testGolden('themes/${side.name}/${shot.nameOn(side)}', side, shot.open);
    }
  }
}

/// [open]'s screen on a [brightness] phone, against test/goldens/[golden]
/// .png.
void _testGolden(
  String golden,
  Brightness brightness,
  Future<void> Function(WidgetTester tester) open,
) {
  testWidgets('${golden.split('/').last} looks as its golden', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await open(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/$golden.png'),
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
