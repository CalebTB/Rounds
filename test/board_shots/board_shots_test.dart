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
//
// The approved screens in each of the four themes are checked here too
// (theme_shots.dart), against test/goldens/themes/.
//
// The few shots that draw the display style are checked apart, with the
// app's display font loaded: board_shots_display_font_test.dart.
@TestOn('linux')
library;

import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';

import '../support/real_font.dart';
import 'board_shot_goldens.dart';
import 'board_shots.dart';
import 'theme_shots.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testBoardShots(boardShots.where((shot) => !shot.displayFont));
  testThemeShots(themeShots.where((shot) => !shot.shot.displayFont));

  test('every golden in a theme belongs to a theme shot', () {
    for (final side in Brightness.values) {
      final pictures = Directory(
        'test/goldens/themes/${side.name}',
      ).listSync().map((file) => file.uri.pathSegments.last);
      expect(
        pictures,
        unorderedEquals([
          for (final shot in themeShots) '${shot.nameOn(side)}.png',
        ]),
      );
    }
  });
}
