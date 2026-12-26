import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/share/share_plus_sheet.dart';
import 'package:rounds/core/share/share_providers.dart';

/// share_plus's own channel to the phone.
const channel = MethodChannel('dev.fluttercommunity.plus/share');

/// path_provider's, which share_plus asks for the temporary folder.
const pathChannel = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return 'dev.fluttercommunity.plus/share/unavailable';
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('opens the phone\'s share sheet with the text', () async {
    await const SharePlusSheet().shareText(
      'Join The Usuals on the app with the code K7Q2XM.',
    );
    final call = calls.single;
    expect(call.method, 'share');
    expect(
      (call.arguments as Map)['text'],
      'Join The Usuals on the app with the code K7Q2XM.',
    );
  });

  test('passes where it opens from, for an iPad', () async {
    await const SharePlusSheet().shareText(
      'K7Q2XM',
      origin: const Rect.fromLTWH(16, 600, 358, 54),
    );
    final arguments = calls.single.arguments as Map;
    expect(arguments['originX'], 16);
    expect(arguments['originY'], 600);
    expect(arguments['originWidth'], 358);
    expect(arguments['originHeight'], 54);
  });

  test('shares a picture as a JPEG file under its name', () async {
    // share_plus writes the bytes to the phone's temporary folder first.
    final folder = Directory.systemTemp.createTempSync('share_plus_sheet');
    addTearDown(() => folder.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async => folder.path);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathChannel, null),
    );
    await const SharePlusSheet().sharePhoto(
      Uint8List.fromList([0xFF, 0xD8, 0xFF]),
      name: 'Photo from Bonfire night.jpg',
      origin: const Rect.fromLTWH(201, 760, 173, 44),
    );
    final arguments = calls.single.arguments as Map;
    final path = (arguments['paths'] as List).single as String;
    expect(path, endsWith('Photo from Bonfire night.jpg'));
    expect(File(path).readAsBytesSync(), [0xFF, 0xD8, 0xFF]);
    expect(arguments['mimeTypes'], ['image/jpeg']);
    expect(arguments['originX'], 201);
    expect(arguments['text'], isNull);
  });

  test('is what features share through', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(shareSheetProvider), isA<SharePlusSheet>());
  });
}
