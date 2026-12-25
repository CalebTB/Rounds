// One board on the design canvas, and how to bring the app to the state it
// draws. The golden test renders each one, light and dark, and compares it
// with its picture in test/goldens/ (docs/board-shots.md).
import 'package:flutter_test/flutter_test.dart';

/// A board, by its file's name, and the steps that open the app on it.
class BoardShot {
  const BoardShot({
    required this.board,
    required this.dark,
    required this.open,
    this.displayFont = false,
  });

  /// The light board, as in `design/screens/light/<board>.dc.html`.
  final String board;

  /// The dark board, as in `design/screens/dark/<dark>.dc.html`, or null
  /// when the board has none.
  final String? dark;

  /// Pumps the app on fakes and brings it to the board's state, settled.
  final Future<void> Function(WidgetTester tester) open;

  /// Whether the screen draws words in the app's display style (the
  /// birthday greeting), so its golden is made with the app's own display
  /// font loaded. Those shots are checked apart, in
  /// `board_shots_display_font_test.dart`: once loaded, the font would
  /// also draw the wordmark on every other shot, whose goldens draw it as
  /// a test draws a font it doesn't have.
  final bool displayFont;
}
