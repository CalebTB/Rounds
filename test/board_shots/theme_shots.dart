// Themes piece 1 (the join) · The four themes on the app's own screens:
// the seven screens Caleb approved the themes on (Dec 24, 2026; the
// "Everyday themes" page of the canvas Rounds Themes), each in every
// theme, light and dark.
//
// A theme changes colours and nothing else, so each is an app screen's own
// board shot with every group in the theme, and is named as its board on
// that canvas: `OceanHome` and `OceanDarkHome`. The boards aren't in
// `design/`, so these aren't in `docs/built-boards.json`; their goldens
// are in `test/goldens/themes/` (docs/board-shots.md, "The themes").
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';

import '../support/every_group_wears.dart';
import 'board_shot.dart';
import 'board_shots.dart';

/// The approved screens, by the name the canvas gives each, and the board
/// shot that opens it.
const _screens = {
  'Home': 'V2SelectorHome',
  'Event': 'V2CostEvent',
  'Chat': 'V2CrewChat',
  'Money': 'V2TabMoney',
  'Menu': 'MvpEventMenu',
  'Card': 'V2BdayCardOpen',
  'Settings': 'MvpSettings',
};

/// One approved screen in one theme.
class ThemeShot {
  ThemeShot(this.theme, this.screen, String of)
    : shot = boardShots.singleWhere((shot) => shot.board == of);

  final GroupTheme theme;

  /// The screen, as the canvas names it (`Home`).
  final String screen;

  /// The app's own shot of that screen.
  final BoardShot shot;

  /// Its board on the canvas on a [brightness] phone: `OceanHome`,
  /// `OceanDarkHome`.
  String nameOn(Brightness brightness) {
    final id = theme.name;
    final side = brightness == Brightness.dark ? 'Dark' : '';
    return '${id[0].toUpperCase()}${id.substring(1)}$side$screen';
  }

  /// Opens the screen, with every group in [theme].
  Future<void> open(WidgetTester tester) {
    everyGroupWears(theme);
    return shot.open(tester);
  }
}

final List<ThemeShot> themeShots = [
  for (final theme in GroupTheme.values)
    if (theme != GroupTheme.original)
      for (final MapEntry(key: screen, value: of) in _screens.entries)
        ThemeShot(theme, screen, of),
];
