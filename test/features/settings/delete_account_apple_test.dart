// Delete account for an account that signs in with Apple (Sprint 15, App
// Review Guideline 5.1.1(v)): Apple's token is revoked first, a closed
// Apple sheet removes nothing, and a failed revoke never stops the
// deletion.

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/apple_revoke.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_apple_revoke.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_settings.dart';
import 'settings_test_kit.dart';

void main() {
  late FakeAuth auth;
  late List<String> calls;
  late FakeAppleRevoke apple;

  Future<void> open(
    WidgetTester tester, {
    AppleRevokeOutcome outcome = AppleRevokeOutcome.notApple,
  }) async {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuth.signedInAs(jordan);
    calls = [];
    apple = FakeAppleRevoke(outcome: outcome, calls: calls);
    await pumpApp(
      tester,
      auth: auth,
      account: FakeAccountRepository(calls: calls),
      devices: FakeDeviceRepository(),
      appleRevoke: apple,
      profilePhotoStore: FakePhotoStore(calls),
      profilePhotos: {jordan.id: 'jordan/photo.jpg'},
      pushMessages: FakePushMessages(),
      pushPermission: FakePushPermission(state: PushPermissionState.allowed),
    );
    await openSettings(tester);
    await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
  }

  Future<void> confirm(WidgetTester tester) =>
      tapAndSettle(tester, sheetButton(strings.settingsDeleteConfirm));

  testWidgets("an email account deletes without Apple's sheet", (tester) async {
    await open(tester);
    await confirm(tester);
    expect(apple.asks, 1);
    expect(calls, ['photo:jordan/photo.jpg', 'delete_account']);
    expect(auth.signOuts, 1);
  });

  testWidgets('an Apple account revokes first, then deletes', (tester) async {
    await open(tester, outcome: AppleRevokeOutcome.revoked);
    await confirm(tester);
    expect(calls, ['apple_revoke', 'photo:jordan/photo.jpg', 'delete_account']);
    expect(auth.signOuts, 1);
  });

  testWidgets("closing Apple's sheet removes nothing; the sheet stays, with "
      'no toast', (tester) async {
    await open(tester, outcome: AppleRevokeOutcome.cancelled);
    await confirm(tester);
    expect(calls, ['apple_revoke']);
    expect(auth.signOuts, 0);
    expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
    expect(find.byType(AppToastView), findsNothing);
    expect(find.text(strings.settingsDeleteFailed), findsNothing);

    // Its red button is ready again, and this time Apple's sheet is
    // answered.
    apple.outcome = AppleRevokeOutcome.revoked;
    await confirm(tester);
    expect(calls, [
      'apple_revoke',
      'apple_revoke',
      'photo:jordan/photo.jpg',
      'delete_account',
    ]);
    expect(auth.signOuts, 1);
  });

  testWidgets("closing the sheet after Apple's was closed does nothing", (
    tester,
  ) async {
    await open(tester, outcome: AppleRevokeOutcome.cancelled);
    await confirm(tester);
    await tapAndSettle(tester, sheetButton(strings.settingsCancel));
    expect(find.text(strings.settingsDeleteTitle), findsNothing);
    expect(find.byType(AppToastView), findsNothing);
    expect(calls, ['apple_revoke']);
    expect(auth.signOuts, 0);
  });

  testWidgets('a failed revoke still deletes', (tester) async {
    await open(tester, outcome: AppleRevokeOutcome.failed);
    await confirm(tester);
    expect(calls, ['apple_revoke', 'photo:jordan/photo.jpg', 'delete_account']);
    expect(auth.signOuts, 1);
  });
}
