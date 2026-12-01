// The phone's notification permission, read through permission_handler
// (Sprint 6, decision 1): what each of its answers means for Allow
// notifications, and what happens on a phone that gives none.
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rounds/core/pushes/phone_push_permission.dart';
import 'package:rounds/core/pushes/push_permission.dart';

void main() {
  group('what the phone says, for pushes', () {
    test('granted is allowed', () {
      expect(
        pushPermissionStateOf(PermissionStatus.granted),
        PushPermissionState.allowed,
      );
    });

    test("iPhone's quiet delivery (provisional) and limited are allowed: "
        'pushes arrive', () {
      expect(
        pushPermissionStateOf(PermissionStatus.provisional),
        PushPermissionState.allowed,
      );
      expect(
        pushPermissionStateOf(PermissionStatus.limited),
        PushPermissionState.allowed,
      );
    });

    test('denied is askable: not asked yet on iPhone and Android 13 and '
        'later, where the prompt can still show', () {
      expect(
        pushPermissionStateOf(PermissionStatus.denied),
        PushPermissionState.askable,
      );
    });

    test('permanently denied and restricted are blocked: only Settings can '
        'turn them on', () {
      expect(
        pushPermissionStateOf(PermissionStatus.permanentlyDenied),
        PushPermissionState.blocked,
      );
      expect(
        pushPermissionStateOf(PermissionStatus.restricted),
        PushPermissionState.blocked,
      );
    });

    test('every answer the phone can give means something', () {
      for (final status in PermissionStatus.values) {
        expect(
          PushPermissionState.values,
          contains(pushPermissionStateOf(status)),
        );
      }
    });
  });

  group('on a phone that gives no answer', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('status and request read as askable rather than failing', () async {
      const permission = PhonePushPermission();
      expect(await permission.status(), PushPermissionState.askable);
      expect(await permission.request(), PushPermissionState.askable);
    });
  });
}
