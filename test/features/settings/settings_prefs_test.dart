// Settings' notification choices: each switch and reminder time saves the
// whole row at once with only itself changed, a failed save is put back
// with a problem toast whose Retry saves it again, offline they can't be
// changed, and a failed read shows the section's error while the rest of
// Settings stays. Help and contact, Privacy policy and Terms are hidden
// while the app config has no address or page, and each opens its own.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Rect;
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/settings/notification_prefs.dart';
import 'package:rounds/features/settings/reminder_tile.dart';
import 'package:rounds/features/settings/settings_failure.dart';
import 'package:rounds/features/settings/settings_providers.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_settings.dart';
import 'settings_test_kit.dart';

void main() {
  const unreachable = SettingsFailure(SettingsFailureKind.unreachable);

  Future<FakeSettingsRepository> open(
    WidgetTester tester, {
    FakeSettingsRepository? settings,
    FakeOnlineStatus? online,
    FakeHelpMail? helpMail,
    FakeLinkOpener? links,
    SettingsLinks? settingsLinks,
  }) async {
    final repo = settings ?? FakeSettingsRepository();
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      settings: repo,
      online: online,
      helpMail: helpMail,
      links: links,
      settingsLinks: settingsLinks,
      pushPermission: FakePushPermission(state: PushPermissionState.allowed),
    );
    await openSettings(tester);
    return repo;
  }

  Finder tile(String label) =>
      onSettings(find.widgetWithText(ReminderTile, label));

  bool switchOn(WidgetTester tester, String title) =>
      tester.widget<AppSwitch>(switchOf(title)).value;

  testWidgets('everything is on by default', (tester) async {
    await open(tester);
    for (final title in [
      strings.settingsEventReminders,
      strings.settingsRsvpNudges,
      strings.settingsChatMessages,
      strings.settingsBalanceReminders,
    ]) {
      expect(switchOn(tester, title), isTrue, reason: title);
    }
    for (final label in [
      strings.settingsLeadWeek,
      strings.settingsLeadDay,
      strings.settingsLeadHours,
    ]) {
      expect(tester.widget<ReminderTile>(tile(label)).picked, isTrue);
    }
  });

  testWidgets('each switch sends the whole row with only itself changed', (
    tester,
  ) async {
    final repo = await open(tester);
    final cases = {
      strings.settingsEventReminders: PrefSwitch.eventReminders,
      strings.settingsRsvpNudges: PrefSwitch.rsvpNudges,
      strings.settingsChatMessages: PrefSwitch.chatMessages,
      strings.settingsBalanceReminders: PrefSwitch.balanceReminders,
    };
    for (final MapEntry(key: title, value: which) in cases.entries) {
      final before = repo.current;
      await tapAndSettle(tester, switchOf(title));
      expect(repo.saved.last, before.withSwitch(which, false), reason: title);
      expect(repo.saved.last.toJson().length, 5);
      expect(switchOn(tester, title), isFalse);
      // Back on, so the next case changes only its own.
      await tapAndSettle(tester, switchOf(title));
      expect(repo.saved.last, NotificationPrefs.allOn, reason: title);
    }
  });

  testWidgets('reminder times toggle and save, down to none', (tester) async {
    final repo = await open(tester);
    await tapAndSettle(tester, tile(strings.settingsLeadWeek));
    expect(repo.saved.last.toJson()['lead_times'], ['day', 'hours']);
    await tapAndSettle(tester, tile(strings.settingsLeadDay));
    await tapAndSettle(tester, tile(strings.settingsLeadHours));
    expect(repo.saved.last.toJson()['lead_times'], isEmpty);
    expect(repo.saved.last.eventReminders, isTrue);
    await tapAndSettle(tester, tile(strings.settingsLeadDay));
    expect(repo.saved.last.toJson()['lead_times'], ['day']);
    expect(
      tester.widget<ReminderTile>(tile(strings.settingsLeadDay)).picked,
      isTrue,
    );
  });

  testWidgets('an unpicked time has its words in the middle; a picked one '
      'centres the tick and words together', (tester) async {
    // Caleb, Dec 5: unpicked tiles kept room for the hidden tick, so their
    // words sat off to one side.
    await open(tester);
    final week = tile(strings.settingsLeadWeek);
    Rect wordsOf(Finder of) => tester.getRect(
      find.descendant(of: of, matching: find.text(strings.settingsLeadWeek)),
    );
    Rect tickOf(Finder of) => tester.getRect(
      find.descendant(of: of, matching: find.byType(TileTick)),
    );

    // Picked: the tick and the words, together, sit in the middle.
    final tileRect = tester.getRect(week);
    final group = tickOf(week).expandToInclude(wordsOf(week));
    expect(group.center.dx, moreOrLessEquals(tileRect.center.dx, epsilon: 1));

    await tapAndSettle(tester, week);
    expect(tester.widget<ReminderTile>(week).picked, isFalse);
    expect(tickOf(week).width, 0);
    expect(
      wordsOf(week).center.dx,
      moreOrLessEquals(tester.getRect(week).center.dx, epsilon: 1),
    );
  });

  testWidgets('a failed save is put back, and Retry saves it again', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.saveFailure = unreachable;
    await tapAndSettle(tester, switchOf(strings.settingsChatMessages));
    expect(switchOn(tester, strings.settingsChatMessages), isTrue);
    expect(find.text(strings.settingsSaveFailed), findsOneWidget);
    expect(repo.saved, isEmpty);

    repo.saveFailure = null;
    await tester.tap(find.text(strings.errorStateRetry));
    await tester.pumpAndSettle();
    expect(switchOn(tester, strings.settingsChatMessages), isFalse);
    expect(repo.saved.single.chatMessages, isFalse);
  });

  testWidgets('a failed reminder time is put back', (tester) async {
    final repo = await open(tester);
    repo.saveFailure = unreachable;
    await tapAndSettle(tester, tile(strings.settingsLeadHours));
    expect(
      tester.widget<ReminderTile>(tile(strings.settingsLeadHours)).picked,
      isTrue,
    );
    expect(find.text(strings.settingsSaveFailed), findsOneWidget);
  });

  testWidgets('offline nothing can be changed, and a line says why', (
    tester,
  ) async {
    final online = FakeOnlineStatus();
    final repo = await open(tester, online: online);
    online.online = false;
    await tester.pumpAndSettle();
    expect(find.text(strings.settingsOfflineDetail), findsOneWidget);
    expect(
      tester
          .widget<AppSwitch>(switchOf(strings.settingsEventReminders))
          .onChanged,
      isNull,
    );
    await tapAndSettle(tester, tile(strings.settingsLeadWeek));
    expect(repo.saved, isEmpty);
    // Sign out still works offline.
    expect(actionRow(strings.settingsSignOut), findsOneWidget);
  });

  testWidgets("a failed read shows the section's error; Retry reads again", (
    tester,
  ) async {
    final repo = FakeSettingsRepository()..loadFailure = unreachable;
    await open(tester, settings: repo);
    expect(find.text(strings.settingsPrefsLoadFailedTitle), findsOneWidget);
    expect(find.byType(AppSwitch), findsNothing);
    expect(actionRow(strings.settingsDeleteAccount), findsOneWidget);

    repo.loadFailure = null;
    await tapAndSettle(
      tester,
      onSettings(sheetButton(strings.errorStateRetry)),
    );
    expect(find.text(strings.settingsPrefsLoadFailedTitle), findsNothing);
    expect(switchOf(strings.settingsEventReminders), findsOneWidget);
  });

  testWidgets('Help, Privacy policy and Terms are hidden while the config '
      'has none of them', (tester) async {
    await open(
      tester,
      settingsLinks: (helpEmail: '', privacyPage: null, termsPage: null),
    );
    expect(find.text(strings.settingsHelp), findsNothing);
    expect(find.text(strings.settingsPrivacy), findsNothing);
    expect(find.text(strings.settingsTerms), findsNothing);
    expect(find.text(strings.settingsCalendarFeed), findsOneWidget);
  });

  testWidgets('the app config gives Help its address (Sprint 15)', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(strings.settingsHelp), findsOneWidget);
  });

  testWidgets('Help writes an email, Privacy policy and Terms open their '
      'pages', (tester) async {
    final mail = FakeHelpMail();
    final links = FakeLinkOpener();
    final privacy = Uri.parse('https://rounds.test/privacy');
    final terms = Uri.parse('https://rounds.test/terms');
    await open(
      tester,
      helpMail: mail,
      links: links,
      settingsLinks: (
        helpEmail: 'help@rounds.test',
        privacyPage: privacy,
        termsPage: terms,
      ),
    );
    await tapAndSettle(tester, onSettings(find.text(strings.settingsHelp)));
    expect(mail.written, ['help@rounds.test']);
    await tapAndSettle(tester, onSettings(find.text(strings.settingsPrivacy)));
    expect(links.opened, [privacy]);
    await tapAndSettle(tester, onSettings(find.text(strings.settingsTerms)));
    expect(links.opened, [privacy, terms]);

    mail.opens = false;
    await tapAndSettle(tester, onSettings(find.text(strings.settingsHelp)));
    expect(find.text(strings.settingsOpenFailed), findsOneWidget);
  });

  testWidgets('the footer says who is signed in', (tester) async {
    await open(tester);
    expect(
      onSettings(
        find.text(
          strings.settingsFooterSignedIn(
            AppConfig.appName,
            AppConfig.versionName,
            sam.email,
          ),
        ),
      ),
      findsOneWidget,
    );
  });
}
