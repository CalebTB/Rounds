// The phone's icon switch over its channel (`rounds/app_icon`, answered in
// ios/Runner/AppDelegate.swift): what each call sends, how the answers are
// read, and that only an iPhone is ever asked.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/app_icon/phone_app_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('rounds/app_icon');
  final calls = <MethodCall>[];
  Future<Object?> Function(MethodCall call)? answer;

  setUp(() {
    calls.clear();
    answer = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
          calls.add(call);
          return answer!(call);
        });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  const phone = NativePhoneAppIcon();

  test('on an iPhone, canChange is the phone\'s answer', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    answer = (_) async => true;
    expect(await phone.canChange(), isTrue);
    expect(calls.single.method, 'canChange');

    answer = (_) async => false;
    expect(await phone.canChange(), isFalse);
  });

  test('Android is never asked: its icon can\'t change', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    answer = (_) async => true;
    expect(await phone.canChange(), isFalse);
    expect(calls, isEmpty);
  });

  test('a build with no icon switch can\'t change it', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    expect(await phone.canChange(), isFalse);
    expect(await phone.current(), isNull);
    await expectLater(
      phone.change('AppIconCoral'),
      throwsA(isA<PhoneAppIconRefused>()),
    );
  });

  test('current is the icon\'s name, and null for the first icon', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    answer = (_) async => 'AppIconMono';
    expect(await phone.current(), 'AppIconMono');
    expect(calls.single.method, 'current');

    answer = (_) async => null;
    expect(await phone.current(), isNull);
  });

  test('change sends the name, and null for the first icon', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    answer = (_) async => null;
    await phone.change('AppIconParty');
    await phone.change(null);

    expect(calls.map((call) => call.method), ['change', 'change']);
    expect(calls.first.arguments, {'name': 'AppIconParty'});
    expect(calls.last.arguments, {'name': null});
  });

  test('a swap the phone refuses is a PhoneAppIconRefused', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    answer = (_) async =>
        throw PlatformException(code: 'refused', message: 'no');
    await expectLater(
      phone.change('AppIconCoral'),
      throwsA(isA<PhoneAppIconRefused>()),
    );
  });
}
