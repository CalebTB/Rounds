import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/mail/phone_mail_app_opener.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(
    () => messenger.setMockMethodCallHandler(
      PhoneMailAppOpener.mailChannel,
      null,
    ),
  );

  group('on iPhone', () {
    test("opens Mail by its own address, message://", () async {
      final asked = <Uri>[];
      final opener = PhoneMailAppOpener(
        platform: TargetPlatform.iOS,
        launch: (address) async {
          asked.add(address);
          return true;
        },
      );
      expect(await opener.open(), isTrue);
      expect(asked, [Uri.parse('message://')]);
    });

    test('says it could not when the phone refuses or throws', () async {
      expect(
        await PhoneMailAppOpener(
          platform: TargetPlatform.iOS,
          launch: (_) async => false,
        ).open(),
        isFalse,
      );
      expect(
        await PhoneMailAppOpener(
          platform: TargetPlatform.iOS,
          launch: (_) async => throw PlatformException(code: 'ACTIVITY'),
        ).open(),
        isFalse,
      );
    });
  });

  group('on Android', () {
    test(
      "asks MainActivity to open the email app, through the channel",
      () async {
        final calls = <String>[];
        messenger.setMockMethodCallHandler(PhoneMailAppOpener.mailChannel, (
          call,
        ) async {
          calls.add(call.method);
          return true;
        });
        final opener = PhoneMailAppOpener(
          platform: TargetPlatform.android,
          launch: (_) async => fail('Android opens through the channel'),
        );
        expect(await opener.open(), isTrue);
        expect(calls, [PhoneMailAppOpener.openMethod]);
      },
    );

    test('says it could not when the phone has no email app', () async {
      messenger.setMockMethodCallHandler(
        PhoneMailAppOpener.mailChannel,
        (call) async => false,
      );
      expect(
        await const PhoneMailAppOpener(platform: TargetPlatform.android).open(),
        isFalse,
      );
    });

    test(
      'says it could not when the channel answers nothing or fails',
      () async {
        // No handler: the channel is missing, as in a build without it.
        expect(
          await const PhoneMailAppOpener(
            platform: TargetPlatform.android,
          ).open(),
          isFalse,
        );
        messenger.setMockMethodCallHandler(
          PhoneMailAppOpener.mailChannel,
          (call) async => throw PlatformException(code: 'ERROR'),
        );
        expect(
          await const PhoneMailAppOpener(
            platform: TargetPlatform.android,
          ).open(),
          isFalse,
        );
      },
    );
  });

  test('anywhere else it says it could not', () async {
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.linux,
      TargetPlatform.windows,
      TargetPlatform.fuchsia,
    ]) {
      expect(
        await PhoneMailAppOpener(
          platform: platform,
          launch: (_) async => true,
        ).open(),
        isFalse,
        reason: platform.name,
      );
    }
  });

  test('MainActivity.kt answers on the same channel and method', () {
    // The Kotlin side is read here, since no Dart test can run it.
    final kotlin = File(
      'android/app/src/main/kotlin/com/calebbyers/rounds/MainActivity.kt',
    ).readAsStringSync();
    expect(kotlin, contains('"${PhoneMailAppOpener.mailChannel.name}"'));
    expect(kotlin, contains('"${PhoneMailAppOpener.openMethod}"'));
    expect(kotlin, contains('Intent.CATEGORY_APP_EMAIL'));
    expect(kotlin, contains('Intent.makeMainSelectorActivity'));
    expect(kotlin, contains('Intent.FLAG_ACTIVITY_NEW_TASK'));
  });
}
