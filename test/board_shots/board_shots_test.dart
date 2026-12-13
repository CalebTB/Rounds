// The goldens: every built board's screen, light and dark, at the boards'
// 390x844 and as iPhone draws it, compared with its picture in
// test/goldens/. A change to how a built screen looks fails here until its
// golden is updated on purpose (docs/board-shots.md):
//   flutter test --update-goldens test/board_shots/board_shots_test.dart
//
// Goldens are made and checked on Linux only, in CI and in cloud threads:
// a Mac draws a few pixels differently, so the test skips itself there.
// They are compared pixel for pixel. A new Flutter that draws an edge a
// pixel differently fails them too: make them again in that pull request,
// and say so under "Look changes".
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/real_font.dart';
import 'board_shots.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  for (final shot in boardShots) {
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
