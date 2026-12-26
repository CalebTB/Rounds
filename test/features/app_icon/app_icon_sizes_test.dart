// The app icon picker and Settings' row (V2AppIconPick, V2AppIconLocked,
// V2SettingsAppIcon) on the smallest and largest phones, at 1x, 2x and the
// largest text: every row, the line under them, the Rounds+ card and its
// button can be reached and read, and no word breaks.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';
import 'package:rounds/features/settings/settings_app_icon_row.dart';
import 'package:rounds/features/settings/settings_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart' show usuals;
import '../settings/settings_test_kit.dart' show onSettings, openSettings;
import 'app_icon_kit.dart';

void main() {
  setUpAll(loadRoboto);
  final sam = testPeople[0];

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<void> open(WidgetTester tester, {required bool plus}) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
          overrides: appIconOn(
            FakePhoneAppIcon(),
            FakeAppIconRepository(every: plus),
          ),
        );
      }

      Future<void> expectRows(WidgetTester tester) async {
        await expectReachable(
          tester,
          onAppIcon(find.byType(TopBarBack)),
          whole: true,
        );
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconTitle)),
        );
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconIntro(AppConfig.appName))),
        );
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconStandardDetail)),
        );
        for (final choice in AppIconChoice.values) {
          await expectReachable(
            tester,
            onAppIcon(find.text(choice.label(strings))),
          );
          await expectReachable(
            tester,
            find.descendant(
              of: iconRow(choice),
              matching: find.byType(AppIconMark),
            ),
            whole: true,
          );
        }
      }

      testWidgets('V2AppIconPick: nothing is clipped $where', (tester) async {
        await open(tester, plus: true);
        await openAppIcon(tester);
        expect(tester.takeException(), isNull);

        await expectRows(tester);
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconFoot(usuals))),
        );
        expectNoBrokenWords(tester, within: find.byType(AppIconScreen));
      });

      testWidgets('V2AppIconLocked: nothing is clipped $where', (tester) async {
        await open(tester, plus: false);
        await openAppIcon(tester);
        expect(tester.takeException(), isNull);

        await expectRows(tester);
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconPlusChip)),
        );
        await expectReachable(
          tester,
          onAppIcon(find.text(strings.appIconLockedBody)),
        );
        await expectReachable(
          tester,
          onAppIcon(find.widgetWithText(AppButton, strings.appIconSeePlus)),
          whole: true,
        );
        expectNoBrokenWords(tester, within: find.byType(AppIconScreen));
      });

      testWidgets('V2SettingsAppIcon: the row is whole $where', (tester) async {
        await open(tester, plus: true);
        await openSettings(tester);
        expect(tester.takeException(), isNull);

        final row = onSettings(find.byType(SettingsAppIconRow));
        await expectReachable(
          tester,
          find.descendant(
            of: row,
            matching: find.text(strings.settingsAppIcon),
          ),
        );
        await expectReachable(
          tester,
          find.descendant(
            of: row,
            matching: find.text(strings.appIconStandard),
          ),
        );
        expectNoBrokenWords(tester, within: find.byType(SettingsScreen));
      });
    }
  }
}
