// The raw App Store screenshots: a few of the board shots, light, drawn in
// a 6.9-inch iPhone simulator with the phone's own status bar. The screens
// run on the board shots' fakes, so no friend's data can appear in one.
// scripts/store_screenshots/take.sh runs this on a Mac: for each line
// "STORE_SHOT <file>" it takes a picture of the simulator while the screen
// holds still (scripts/store_screenshots/README.md).
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/board_shots/board_shots.dart';

/// Each picture's file name, in the store's order, and the board it shows.
const _shots = {
  '1-home': 'V2BdayHome',
  '2-crew-chat': 'V2HeadcountCard',
  '3-birthday-plan': 'V2BdayPlan',
  '4-birthday-card': 'V2BdayCardOpen',
  '5-event': 'MvpEvent',
  '6-poll': 'MvpPoll',
  '7-money': 'V2TabMoney',
  '8-santa': 'MvpSantaRevealed',
  '9-chat': 'V2ChatReactions',
};

/// How long each screen holds still for its picture.
const _hold = Duration(seconds: 5);

/// As in board_shots_test.dart: typing never raises the simulator's keyboard.
class _StoreShotsBinding extends IntegrationTestWidgetsFlutterBinding {
  @override
  bool get registerTestTextInput => true;
}

void main() {
  _StoreShotsBinding();

  for (final MapEntry(key: file, value: board) in _shots.entries) {
    testWidgets(file, (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await boardShots.singleWhere((shot) => shot.board == board).open(tester);
      // The simulator's own size, scale and safe area, not the boards'.
      tester.view.reset();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      debugPrint('STORE_SHOT $file');
      await Future<void>.delayed(_hold);
    });
  }
}
