// The goldens of the board shots that draw words in the app's display
// style (the birthday greeting), made with the app's own display font
// loaded, as the phone draws it. Apart from board_shots_test.dart, since
// the font, once loaded, would draw the wordmark on every other shot too:
//   flutter test --update-goldens test/board_shots/board_shots_display_font_test.dart
//
// Linux only, as board_shots_test.dart is.
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/real_font.dart';
import 'board_shot_goldens.dart';
import 'board_shots.dart';
import 'theme_shots.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
    await loadDisplayFont();
  });

  testBoardShots(boardShots.where((shot) => shot.displayFont));
  testThemeShots(themeShots.where((shot) => shot.shot.displayFont));
}
