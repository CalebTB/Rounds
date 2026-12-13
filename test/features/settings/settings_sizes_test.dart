// Settings and its sheets hold on a small and a large phone at 1x, 2x and
// 3.1x text: every row, switch and tile readable and reachable by
// scrolling, no word broken, with Help, Privacy policy and Terms shown.
// Settings with the pushes-off banner, the Sign out and Delete account
// sheets, and the owner's sheet too.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/settings/reminder_tile.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_pushes.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'settings_test_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      Future<void> open(
        WidgetTester tester, {
        PushPermissionState pushes = PushPermissionState.allowed,
        bool owner = false,
      }) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(owner ? sam : jordan),
          pushPermission: FakePushPermission(state: pushes),
          settingsLinks: (
            helpEmail: 'help@rounds.test',
            privacyPage: Uri.parse('https://rounds.test/privacy'),
            termsPage: Uri.parse('https://rounds.test/terms'),
          ),
          phone: phone,
          textScale: scale,
        );
        await openSettings(tester);
        expect(tester.takeException(), isNull);
      }

      testWidgets('MvpSettings: every row is readable $where', (tester) async {
        await open(tester);
        // Back to Profile; at the largest text on the smallest phone the
        // chevron shows alone, as the TopBar README has it.
        await expectReachable(tester, find.byType(TopBarBack));
        for (final title in [
          strings.settingsEventReminders,
          strings.settingsRsvpNudgesDetail,
          strings.settingsChatMessages,
          strings.settingsBalanceRemindersDetail,
        ]) {
          await expectReachable(tester, onSettings(find.text(title)));
        }
        await expectReachable(
          tester,
          switchOf(strings.settingsBalanceReminders),
        );
        for (final label in [
          strings.settingsLeadWeek,
          strings.settingsLeadDay,
          strings.settingsLeadHours,
        ]) {
          await expectReachable(
            tester,
            onSettings(find.widgetWithText(ReminderTile, label)),
          );
        }
        await expectReachable(
          tester,
          onSettings(find.text(strings.settingsCalendarFeedDetail)),
        );
        for (final title in [
          strings.settingsHelp,
          strings.settingsPrivacy,
          strings.settingsTerms,
        ]) {
          await expectReachable(tester, onSettings(find.text(title)));
        }
        await expectReachable(tester, actionRow(strings.settingsSignOut));
        await expectReachable(tester, actionRow(strings.settingsDeleteAccount));
        await expectReachable(
          tester,
          onSettings(
            find.text(
              strings.settingsFooterSignedIn(
                AppConfig.appName,
                AppConfig.versionName,
                jordan.email,
              ),
            ),
          ),
          tappable: false,
        );
        expectNoBrokenWords(tester);
      });

      testWidgets('MvpSettingsOff: the banner and Turn on hold $where', (
        tester,
      ) async {
        await open(tester, pushes: PushPermissionState.blocked);
        await expectReachable(
          tester,
          onSettings(
            find.text(strings.settingsPushesOffTitle(AppConfig.appName)),
          ),
          tappable: false,
        );
        await expectReachable(
          tester,
          onSettings(find.text(strings.settingsPushesOffDetail)),
          tappable: false,
        );
        await expectReachable(
          tester,
          onSettings(
            find.widgetWithText(AppButton, strings.settingsPushesTurnOn),
          ),
          whole: true,
        );
        expectNoBrokenWords(tester);
      });

      Future<void> expectSheet(
        WidgetTester tester, {
        required String title,
        required String message,
        required String confirm,
      }) async {
        await expectReachable(tester, find.text(title), tappable: false);
        await expectReachable(tester, find.text(message), tappable: false);
        await expectReachable(tester, sheetButton(confirm), whole: true);
        await expectReachable(
          tester,
          sheetButton(strings.settingsCancel),
          whole: true,
        );
        expectNoBrokenWords(tester);
      }

      testWidgets('MvpSettingsSignOut: the sheet holds $where', (tester) async {
        await open(tester);
        await tapAndSettle(tester, actionRow(strings.settingsSignOut));
        await expectSheet(
          tester,
          title: strings.settingsSignOutTitle,
          message: strings.settingsSignOutBodyEmail,
          confirm: strings.settingsSignOutConfirm,
        );
      });

      testWidgets('MvpSettingsDelete: the sheet holds $where', (tester) async {
        await open(tester);
        await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
        await expectSheet(
          tester,
          title: strings.settingsDeleteTitle,
          message: strings.settingsDeleteBody('The Usuals'),
          confirm: strings.settingsDeleteConfirm,
        );
      });

      testWidgets("the owner's sheet holds $where", (tester) async {
        await open(tester, owner: true);
        await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
        await expectSheet(
          tester,
          title: strings.settingsOwnerTitle('The Usuals'),
          message: strings.settingsOwnerBody('The Usuals'),
          confirm: strings.settingsOwnerConfirm,
        );
      });
    }
  }
}
