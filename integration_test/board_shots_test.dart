// The canvas screenshots: every built board's screen, light and dark, as
// the iPhone simulator draws it, with iPhone's own font. Each picture goes
// to build/board_shots/<light|dark>/<board>.png through
// test_driver/board_shots.dart. Run it on a Mac with scripts/board_shots.sh
// (docs/board-shots.md). The same shot list makes the goldens in test/.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/board_shots/board_shots.dart';
import '../test/board_shots/theme_shots.dart';

/// The integration binding, with the test text input the goldens use, so
/// typing into a field never raises the simulator's own keyboard, which the
/// boards don't draw and which pushes the screen out of reach.
class _BoardShotsBinding extends IntegrationTestWidgetsFlutterBinding {
  @override
  bool get registerTestTextInput => true;
}

/// The boards to draw, by name and comma-separated, for a retake of a few
/// (`BOARD_SHOTS_ONLY=V2TourLarge,DarkV2TourLarge scripts/board_shots.sh`).
/// Empty draws them all.
const _only = String.fromEnvironment('BOARD_SHOTS_ONLY');

void main() {
  _BoardShotsBinding();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final only = _only.isEmpty ? const <String>{} : _only.split(',').toSet();

  void take(
    String side,
    String name,
    Brightness brightness,
    Future<void> Function(WidgetTester tester) open,
  ) {
    if (only.isNotEmpty && !only.contains(name)) return;
    testWidgets(name, (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await open(tester);
      // The shot list sets the boards' 390x844 at 1x, as the goldens
      // need. Here the simulator's own size and scale draw it instead.
      tester.view.reset();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await binding.takeScreenshot('$side/$name');
    });
  }

  for (final shot in boardShots) {
    take('light', shot.board, Brightness.light, shot.open);
    if (shot.dark case final dark?) {
      take('dark', dark, Brightness.dark, shot.open);
    }
  }
  for (final shot in themeShots) {
    for (final side in Brightness.values) {
      take(side.name, shot.nameOn(side), side, shot.open);
    }
  }
}
