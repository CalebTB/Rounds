import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/share/share_plus_sheet.dart';
import 'package:rounds/core/share/share_providers.dart';

/// share_plus's own channel to the phone.
const channel = MethodChannel('dev.fluttercommunity.plus/share');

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

  test('is what features share through', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(shareSheetProvider), isA<SharePlusSheet>());
  });
}
