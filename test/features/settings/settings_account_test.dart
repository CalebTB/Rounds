// Settings' Sign out and Delete account. Sign out asks first, then forgets
// this phone's token, the person's waiting messages, saved chats and the
// pay links ask, and signs out. Delete account sends the group's owner to
// transfer it first, unless nobody else is in it (decision 27); anyone else is asked, then their photo is deleted,
// then the account, then they are signed out. The server finding them the
// owner opens the owner's sheet; no answer leaves them signed in, with a
// problem toast.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/pay_links/prefs_pay_links_ask_store.dart';
import 'package:rounds/features/settings/settings_failure.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_chat_outbox.dart';
import '../../support/fake_chat_thread_copies.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_photos.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_saved_plans_store.dart';
import '../../support/fake_settings.dart';
import '../../support/router_path.dart';
import '../../support/saved_plans_kit.dart' as kit;
import 'settings_test_kit.dart';

void main() {
  ChatOutboxEntry waiting(String id, String author) => ChatOutboxEntry(
    clientId: id,
    room: ChatRoom.event('e1'),
    authorId: author,
    body: 'On my way',
    createdAt: DateTime.utc(2026, 12, 2, 18),
  );

  group('Sign out', () {
    late FakeAuth auth;
    late FakeDeviceRepository devices;
    late FakeChatOutbox outbox;
    late FakeChatThreadCopies copies;
    late FakeSavedPlansStore savedPlans;

    Future<void> open(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        PrefsPayLinksAskStore.keyFor(jordan.id): true,
        PrefsPayLinksAskStore.keyFor(sam.id): true,
      });
      auth = FakeAuth.signedInAs(jordan);
      devices = FakeDeviceRepository();
      outbox = FakeChatOutbox([
        waiting('c1', jordan.id),
        waiting('c2', sam.id),
      ]);
      copies = FakeChatThreadCopies();
      copies.copies['${jordan.id}:e1'] = const ChatThreadCopy(
        messages: [],
        reported: {},
        muted: false,
      );
      // Home's saved plans, Jordan's and Sam's (Sprint 15).
      savedPlans = FakeSavedPlansStore();
      savedPlans.put(kit.savedPlans(personId: sam.id));
      await pumpApp(
        tester,
        auth: auth,
        devices: devices,
        chatOutbox: outbox,
        chatCopies: copies,
        savedPlans: savedPlans,
        // Offline, so the chat doesn't send the waiting message itself,
        // and Sign out works with no connection.
        online: FakeOnlineStatus(online: false),
        pushMessages: FakePushMessages(currentToken: 'jordan-phone'),
        pushPermission: FakePushPermission(state: PushPermissionState.allowed),
      );
      await openSettings(tester);
    }

    testWidgets('asks first; Cancel leaves everything', (tester) async {
      await open(tester);
      await tapAndSettle(tester, actionRow(strings.settingsSignOut));
      expect(find.text(strings.settingsSignOutTitle), findsOneWidget);
      // Sign in with Apple is off, so the line leaves it out.
      expect(find.text(strings.settingsSignOutBodyEmail), findsOneWidget);

      await tapAndSettle(tester, sheetButton(strings.settingsCancel));
      expect(find.text(strings.settingsSignOutTitle), findsNothing);
      expect(auth.signOuts, 0);
      expect(devices.forgets, isEmpty);
      expect(outbox.entries, hasLength(2));
    });

    testWidgets("clears this person's things on the phone, then signs out", (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, actionRow(strings.settingsSignOut));
      await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));

      expect(devices.forgets.single.token, 'jordan-phone');
      expect(outbox.entries.map((e) => e.clientId), ['c2']);
      expect(copies.cleared, [jordan.id]);
      expect(copies.of(jordan.id, 'e1'), isNull);
      expect(savedPlans.cleared, [jordan.id]);
      expect(savedPlans.plans[jordan.id], isNull);
      expect(savedPlans.plans[sam.id], isNotNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PrefsPayLinksAskStore.keyFor(jordan.id)), isNull);
      expect(prefs.getBool(PrefsPayLinksAskStore.keyFor(sam.id)), isTrue);
      expect(auth.signOuts, 1);
    });

    testWidgets('a clean-up step failing never stops the sign-out', (
      tester,
    ) async {
      await open(tester);
      copies.failure = StateError('disk full');
      await tapAndSettle(tester, actionRow(strings.settingsSignOut));
      await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));
      expect(auth.signOuts, 1);
    });

    testWidgets('a failed sign-out says so, and Retry tries again', (
      tester,
    ) async {
      await open(tester);
      auth.signOutError = Exception('offline');
      await tapAndSettle(tester, actionRow(strings.settingsSignOut));
      await tapAndSettle(tester, sheetButton(strings.settingsSignOutConfirm));
      expect(find.text(strings.settingsSignOutFailed), findsOneWidget);

      auth.signOutError = null;
      await tester.tap(find.text(strings.errorStateRetry));
      await tester.pumpAndSettle();
      expect(auth.signOuts, 2);
    });
  });

  group('Delete account', () {
    late FakeAuth auth;
    late List<String> calls;
    late FakeAccountRepository account;
    late FakeDeviceRepository devices;

    Future<void> open(WidgetTester tester, {bool owner = false}) async {
      SharedPreferences.setMockInitialValues({});
      auth = FakeAuth.signedInAs(owner ? sam : jordan);
      calls = [];
      account = FakeAccountRepository(calls: calls);
      devices = FakeDeviceRepository();
      await pumpApp(
        tester,
        auth: auth,
        account: account,
        devices: devices,
        profilePhotoStore: FakePhotoStore(calls),
        profilePhotos: {jordan.id: 'jordan/photo.jpg'},
        pushMessages: FakePushMessages(),
        pushPermission: FakePushPermission(state: PushPermissionState.allowed),
      );
      await openSettings(tester);
    }

    testWidgets('the owner is sent to give the group away first', (
      tester,
    ) async {
      await open(tester, owner: true);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      expect(
        find.text(strings.settingsOwnerTitle('The Usuals')),
        findsOneWidget,
      );
      expect(find.text(strings.settingsDeleteTitle), findsNothing);

      await tapAndSettle(tester, sheetButton(strings.settingsOwnerConfirm));
      expect(find.byType(ManageScreen), findsOneWidget);
      expect(
        routerPath(tester),
        AppRoutes.groupSettingsOverSettingsOn(AppRoutes.home),
      );
      expect(calls, isEmpty);
      expect(auth.signOuts, 0);

      // Its back reads Settings and returns there.
      final back = find.descendant(
        of: find.byType(ManageScreen),
        matching: find.byType(TopBarBack),
      );
      expect(
        find.descendant(
          of: back,
          matching: find.text(strings.calendarFeedBack),
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, back);
      expect(routerPath(tester), AppRoutes.settingsOn(AppRoutes.home));
    });

    testWidgets('an owner alone in the group is asked, the group\'s photo '
        'goes, then the account with the group, then they are signed out '
        '(decision 27)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      auth = FakeAuth.signedInAs(sam);
      calls = [];
      account = FakeAccountRepository(calls: calls);
      devices = FakeDeviceRepository();
      final crew = FakeCrewRepository(caller: () => auth.current?.id);
      final solo = crew.addGroup(name: 'Just Sam', members: [sam.id]);
      crew.setPhotoElsewhere(solo, '$solo/photo-1.jpg');
      final groupPhotos = FakeGroupPhotoStore();
      await pumpApp(
        tester,
        auth: auth,
        account: account,
        devices: devices,
        crew: crew,
        groupPhotos: groupPhotos,
        profilePhotoStore: FakePhotoStore(calls),
        pushMessages: FakePushMessages(),
        pushPermission: FakePushPermission(state: PushPermissionState.allowed),
      );
      await openSettings(tester);

      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      expect(find.text(strings.settingsOwnerTitle('Just Sam')), findsNothing);
      expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
      expect(
        find.text(strings.settingsDeleteBodySoleOwner('Just Sam')),
        findsOneWidget,
      );

      await tapAndSettle(tester, sheetButton(strings.settingsDeleteConfirm));
      expect(groupPhotos.deleted, ['$solo/photo-1.jpg']);
      expect(calls, ['delete_account']);
      expect(auth.signOuts, 1);
    });

    testWidgets('asks, deletes the photo, then the account, then signs out', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
      expect(
        find.text(strings.settingsDeleteBody('The Usuals')),
        findsOneWidget,
      );

      account.hold = Completer<void>();
      await tester.tap(sheetButton(strings.settingsDeleteConfirm));
      await tester.pump();
      expect(find.text(strings.settingsDeleting), findsWidgets);
      expect(calls, ['photo:jordan/photo.jpg']);

      account.hold!.complete();
      await tester.pumpAndSettle();
      expect(calls, ['photo:jordan/photo.jpg', 'delete_account']);
      expect(auth.signOuts, 1);
      // The server took the token with the account.
      expect(devices.forgets, isEmpty);
    });

    testWidgets('Cancel deletes nothing', (tester) async {
      await open(tester);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      await tapAndSettle(tester, sheetButton(strings.settingsCancel));
      expect(calls, isEmpty);
      expect(auth.signOuts, 0);
    });

    testWidgets("the server finding them the owner opens the owner's sheet", (
      tester,
    ) async {
      await open(tester);
      account.failure = const SettingsFailure(
        SettingsFailureKind.ownerMustTransfer,
      );
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      await tapAndSettle(tester, sheetButton(strings.settingsDeleteConfirm));
      expect(
        find.text(strings.settingsOwnerTitle('The Usuals')),
        findsOneWidget,
      );
      expect(auth.signOuts, 0);
    });

    testWidgets('no answer: a toast, still signed in, nothing removed', (
      tester,
    ) async {
      await open(tester);
      account.failure = const SettingsFailure(SettingsFailureKind.unreachable);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
      await tapAndSettle(tester, sheetButton(strings.settingsDeleteConfirm));
      expect(find.text(strings.settingsDeleteFailed), findsOneWidget);
      expect(find.text(strings.settingsDeleteTitle), findsNothing);
      expect(auth.signOuts, 0);
      expect(calls.contains('delete_account'), isFalse);

      // Retry asks again.
      await tester.tap(find.text(strings.errorStateRetry));
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsDeleteTitle), findsOneWidget);
    });
  });
}
