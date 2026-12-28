// Motion 69 (design/motion/MotionNudgeVoice.dc.html): on a pick the check
// pops in and the samples change their words one after another, top to
// bottom, never changing size. With Reduce Motion on they all fade at once.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/nudge_voice/nudge_voice.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/real_font.dart';
import 'nudge_voice_kit.dart';

void main() {
  setUpAll(loadRoboto);

  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = BoardWorld()..groupLimits.limits = fakePlusGroupLimits;
    await world.pump(tester, phone: phone, textScale: textScale);
    await openNudgeVoice(tester);
  }

  List<Rect> rects(WidgetTester tester) => [
    for (var i = 0; i < 3; i++) tester.getRect(samples().at(i)),
  ];

  /// How far each sample is from Standard to Playful, 0 to 1.
  List<double> playful(WidgetTester tester) => [
    for (var i = 0; i < 3; i++) wordsIn(tester, i)[NudgeVoice.playful]!,
  ];

  testWidgets('the samples change one after another, `durationStagger` apart, '
      'the old words out as the new come in', (tester) async {
    await open(tester);
    await tester.tap(voiceRow(NudgeVoice.playful));
    await tester.pump();
    await tester.pump();
    expect(playful(tester), [0, 0, 0]);

    await tester.pump(AppDurations.durationStagger);
    await tester.pump();
    final [first, second, third] = playful(tester);
    expect(first, inExclusiveRange(0, 1));
    expect(first, greaterThan(second));
    expect(third, 0);
    final words = wordsIn(tester, 0);
    expect(words[NudgeVoice.standard], closeTo(1 - first, 0.001));

    await letVoiceLand(tester);
    expect(playful(tester), [1, 1, 1]);
    expect(checkOf(tester, NudgeVoice.playful), 1);
  });

  for (final (phone, scale) in [
    (everydayPhone, 1.0),
    (smallestPhone, phoneTextScales.last),
  ]) {
    testWidgets('a sample never changes size, in any voice or on the way, on '
        'the ${phone.name} at ${scale}x text', (tester) async {
      await open(tester, phone: phone, textScale: scale);
      final before = rects(tester);
      for (final voice in [
        NudgeVoice.playful,
        NudgeVoice.dry,
        NudgeVoice.standard,
      ]) {
        await tester.ensureVisible(voiceRow(voice));
        await tester.pumpAndSettle();
        final at = rects(tester);
        await tester.tap(voiceRow(voice));
        for (var i = 0; i < 12; i++) {
          await tester.pump(AppDurations.durationStagger);
          expect(rects(tester), at, reason: '${voice.name}, step $i');
        }
      }
      expect(
        [for (final rect in rects(tester)) rect.size],
        [for (final rect in before) rect.size],
      );
    });
  }

  testWidgets('with Reduce Motion on, all three fade together at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    await tester.tap(voiceRow(NudgeVoice.playful));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final fading = playful(tester);
    expect(fading.first, inExclusiveRange(0, 1));
    expect(fading.toSet(), hasLength(1));
    await tester.pump(AppDurations.durationFast);
    expect(playful(tester), [1, 1, 1]);
  });
}
