import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/real_font.dart';
import 'main.dart';

/// The test screen with the phone's side played by hand: what it shows
/// for an emoji, a letter and two emoji at once.
void main() {
  const channel = MethodChannel('rounds/emoji_test');
  final calls = <String>[];

  setUp(() async {
    calls.clear();
    await loadRoboto();
    await loadRobotoAsIphoneFont();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (call.method == 'info') {
            return {
              'phone': 'iPhone17,2',
              'system': 'iOS 27.2',
              'keyboards': ['en-US', 'emoji'],
            };
          }
          return null;
        });
    // No Android here: the picker's view is made by a stand-in that draws
    // nothing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
          final said = call.arguments;
          return switch (call.method) {
            'create' => 1,
            'resize' when said is Map => {
              'width': said['width'],
              'height': said['height'],
            },
            _ => null,
          };
        });
  });

  Future<void> phoneSays(WidgetTester tester, String name, Map said) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(name, said)),
      (_) {},
    );
    await tester.pump();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('the test screen on $platform', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ProviderScope(child: EmojiTestApp()));
      await tester.pump();
      expect(find.textContaining('Tap the last spot'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('React with another emoji'));
      await tester.pump();
      if (platform == TargetPlatform.iOS) {
        expect(calls, contains('open'));
        await phoneSays(tester, 'opened', {
          'became': true,
          'showing': 'emoji',
          'wanted': 'emoji',
          'keyboards': ['en-US', 'emoji'],
          'ms': 4,
        });
        await phoneSays(tester, 'keyboard', {
          'what': 'willShow',
          'height': 336.0,
          'duration': 250,
          'ms': 30,
        });
      }
      await phoneSays(tester, 'text', {'text': '👍🏽', 'ms': 900});
      expect(find.textContaining('one emoji: it would be sent'), findsOne);
      expect(find.textContaining('U+1F44D U+1F3FD'), findsOne);

      await phoneSays(tester, 'text', {'text': 'a', 'ms': 1500});
      expect(find.textContaining('not one emoji'), findsOne);
      expect(find.textContaining('That’s a letter'), findsOne);

      await phoneSays(tester, 'text', {'text': '🥧🥧', 'ms': 2100});
      expect(find.textContaining('not one emoji'), findsNWidgets(2));

      debugDefaultTargetPlatformOverride = null;
    });
  }
}
