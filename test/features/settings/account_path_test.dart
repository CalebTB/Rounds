// Sprint 11's "Done when" lines 3 and 6 as a friend walks them: Delete
// account can be started from inside the app, from Home through your
// initial, Your profile and Settings (Apple's rule 5.1.1(v)); and Sign out
// lands on Welcome, and signing in again lands back on Home.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_chat_outbox.dart';
import '../../support/fake_chat_thread_copies.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_settings.dart';
import 'settings_test_kit.dart';

/// A FakeAuth whose sign-out lands as it does in Supabase: nobody is
/// signed in afterwards.
class _SignOutLands extends FakeAuth {
  // ignore: use_super_parameters
  _SignOutLands(TestPerson person) : super.signedInAs(person);

  @override
  Future<void> signOut() async {
    await super.signOut();
    emit(null);
  }
}

void main() {
  Future<_SignOutLands> openHome(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final auth = _SignOutLands(jordan);
    await pumpApp(
      tester,
      auth: auth,
      account: FakeAccountRepository(calls: []),
      devices: FakeDeviceRepository(),
      chatOutbox: FakeChatOutbox([]),
      chatCopies: FakeChatThreadCopies(),
      online: FakeOnlineStatus(online: false),
      pushMessages: FakePushMessages(),
      pushPermission: FakePushPermission(state: PushPermissionState.allowed),
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    return auth;
  }

  Future<void> goToSettings(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(AccountButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(YouScreen), findsOneWidget);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(YouScreen),
        matching: find.text(strings.youSettings),
      ),
    );
  }

  testWidgets('Delete account is reachable from Home and asks first', (
    tester,
  ) async {
    await openHome(tester);
    await goToSettings(tester);
    await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
    expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
    expect(sheetButton(strings.settingsDeleteConfirm), findsOneWidget);
  });

  testWidgets('Sign out lands on Welcome; signing in again brings Home back', (
    tester,
  ) async {
    final auth = await openHome(tester);
    await goToSettings(tester);
    await tapAndSettle(tester, actionRow(strings.settingsSignOut));
    await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));

    expect(auth.signOuts, 1);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    auth.emit(jordan);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
  });
}
