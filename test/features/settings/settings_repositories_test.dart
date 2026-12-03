// Settings on the server: the requests the settings and account
// repositories send to my_notification_prefs, set_notification_prefs and
// delete_account, against a stand-in for Supabase's REST API, and their
// errors read by SQLSTATE alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/settings/notification_prefs.dart';
import 'package:rounds/features/settings/settings_failure.dart';
import 'package:rounds/features/settings/supabase_account_repository.dart';
import 'package:rounds/features/settings/supabase_settings_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;

  setUp(() async => server = await FakePostgrest.start());
  tearDown(() => server.stop());

  Matcher failsWith(SettingsFailureKind kind) =>
      throwsA(isA<SettingsFailure>().having((f) => f.kind, 'kind', kind));

  group('notification prefs', () {
    test('reads the one row, the reminder times in any order', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'event_reminders': true,
            'rsvp_nudges': false,
            'chat_messages': true,
            'balance_reminders': false,
            'lead_times': ['hours', 'week'],
          },
        ],
      );
      final prefs = await SupabaseSettingsRepository(server.client).prefs();
      expect(server.seen.single.target, 'rpc/my_notification_prefs');
      expect(prefs.rsvpNudges, isFalse);
      expect(prefs.balanceReminders, isFalse);
      expect(prefs.leadTimes, {LeadTime.week, LeadTime.hours});
    });

    test('no reminder times at all is a choice too', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'event_reminders': true,
            'rsvp_nudges': true,
            'chat_messages': true,
            'balance_reminders': true,
            'lead_times': <String>[],
          },
        ],
      );
      final prefs = await SupabaseSettingsRepository(server.client).prefs();
      expect(prefs.leadTimes, isEmpty);
    });

    test('saves the whole row', () async {
      server.answer = (_) => (status: 204, body: null);
      await SupabaseSettingsRepository(server.client).save(
        NotificationPrefs.allOn
            .withSwitch(PrefSwitch.chatMessages, false)
            .withLeadTime(LeadTime.day, false),
      );
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/set_notification_prefs');
      expect(request.body, {
        'event_reminders': true,
        'rsvp_nudges': true,
        'chat_messages': false,
        'balance_reminders': true,
        'lead_times': ['week', 'hours'],
      });
    });

    test('an answer that is not one row is refused', () async {
      server.answer = (_) => (status: 200, body: <Object>[]);
      await expectLater(
        SupabaseSettingsRepository(server.client).prefs(),
        failsWith(SettingsFailureKind.refused),
      );
    });

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        SupabaseSettingsRepository(server.client).save(NotificationPrefs.allOn),
        failsWith(SettingsFailureKind.unreachable),
      );
    });
  });

  group('delete account', () {
    test('calls delete_account with nothing else', () async {
      server.answer = (_) => (status: 204, body: null);
      await SupabaseAccountRepository(server.client).deleteAccount();
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/delete_account');
    });

    test('errors are told apart by SQLSTATE, never by message', () async {
      final cases = {
        'RD022': SettingsFailureKind.ownerMustTransfer,
        'RD001': SettingsFailureKind.signedOut,
        '42501': SettingsFailureKind.refused,
      };
      for (final MapEntry(key: code, value: kind) in cases.entries) {
        server.answer = (_) => postgrestError(code, message: 'not_signed_in');
        await expectLater(
          SupabaseAccountRepository(server.client).deleteAccount(),
          failsWith(kind),
          reason: code,
        );
      }
    });

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        SupabaseAccountRepository(server.client).deleteAccount(),
        failsWith(SettingsFailureKind.unreachable),
      );
    });
  });
}
