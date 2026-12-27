// Motion 57 on the event chat's photo card (photos-2, Part A): the
// question fades into the count, and each photo pops into its spot from
// 0.6 to its size; with Reduce Motion on they only fade.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/ask/photo_pops_in.dart';
import 'package:rounds/features/photos/data/event_photo.dart';

import '../../../support/app_harness.dart';
import 'photo_ask_kit.dart';

/// The scale each photo on the card is drawn at, newest first.
List<double> _scales(WidgetTester tester) => [
  for (final photo in onCard(find.byType(PhotoPopsIn)).evaluate())
    tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byElementPredicate((element) => element == photo),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .storage[0],
];

/// [photos] land on the event: read again and on the card, with the motion
/// just begun.
Future<void> _land(
  WidgetTester tester,
  ChatWorld world,
  List<EventPhoto> photos,
) async {
  world.nowHas(photos);
  for (var i = 0; i < 6; i++) {
    await tester.pump();
  }
  // One frame starts the pop, the next is part way through it.
  await tester.pump(AppDurations.durationStagger);
  await tester.pump(AppDurations.durationPress);
}

/// The words on the card fading out or in.
bool _bothTitles(WidgetTester tester) =>
    onCard(find.text(strings.photosAskTitle)).evaluate().isNotEmpty &&
    onCard(find.text(strings.photosAskCountTitle)).evaluate().isNotEmpty;

void main() {
  testWidgets('the question fades into the count and the photos pop in, one '
      'after another', (tester) async {
    final world = askWorld();
    await world.open(tester, askId);
    await _land(tester, world, askPhotos(3, [riley]));

    expect(_bothTitles(tester), isTrue);
    final early = _scales(tester);
    expect(early, hasLength(3));
    expect(early.first, greaterThan(early.last));
    expect(early.last, lessThan(1));
    await tester.pumpAndSettle();
    expect(_scales(tester), [1, 1, 1]);
    expect(_bothTitles(tester), isFalse);
  });

  testWidgets('a photo there already stays put as a new one pops in', (
    tester,
  ) async {
    final world = askWorld(photos: askPhotos(1, [riley]));
    await world.open(tester, askId);
    expect(_scales(tester), [1], reason: 'read with the chat: no pop');
    await _land(tester, world, [
      photoOf('new', eventId: askId, userId: alex.id, minutesAgo: -5),
      ...askPhotos(1, [riley]),
    ]);
    final scales = _scales(tester);
    expect(scales.first, isNot(1));
    expect(scales.last, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('with Reduce Motion on the photos only fade', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = askWorld();
    await world.open(tester, askId);
    await _land(tester, world, askPhotos(2, [riley]));
    expect(_scales(tester), [1, 1]);
    final fading = tester.widgetList<Opacity>(
      find.descendant(
        of: onCard(find.byType(PhotoPopsIn)),
        matching: find.byType(Opacity),
      ),
    );
    expect(fading.first.opacity, lessThan(1));
    await tester.pumpAndSettle();
  });
}
