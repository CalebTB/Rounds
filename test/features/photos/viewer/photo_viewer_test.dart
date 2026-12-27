// One photo open (V2PhotoOpen, V2PhotoWide, V2PhotoZoom, V2PhotoGone) and
// how it opens, moves and closes (Motion 53 · A photo opens): out of its
// tile, a swipe to the next, zoom, one tap for the controls, and the pull
// down that carries on into its tile in one move.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/data/event_photo.dart';
import 'package:rounds/features/photos/viewer/photo_open_bars.dart';
import 'package:rounds/features/photos/viewer/photo_open_button.dart';
import 'package:rounds/features/photos/viewer/photo_pager.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_view.dart';

import '../../../support/app_harness.dart';
import 'photo_viewer_kit.dart';

void main() {
  testWidgets('a tile opens its photo: which one it is, who added it and '
      'when, Save and Share', (tester) async {
    await pumpOpenPhoto(tester);
    expect(viewer, findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    // Noon in UTC on Oct 18 is 6 AM in Central.
    expect(find.text('Sun, Oct 18 · 6 AM'), findsOneWidget);
    expect(find.widgetWithText(PhotoOpenButton, 'Save'), findsOneWidget);
    expect(find.widgetWithText(PhotoOpenButton, 'Share'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    expect(find.bySemanticsLabel('More'), findsOneWidget);
    expect(controlsShown(tester), 1);

    // The whole photo, as wide as the screen, between the bars.
    final photo = tester.getRect(pictures);
    expect(photo.width, closeTo(390, 0.01));
    expect(photo.height, closeTo(390 * 3 / 4, 0.01));
    final bar = tester.getRect(find.byType(PhotoOpenTopBar));
    final footer = tester.getRect(find.byType(PhotoOpenFooter));
    expect(photo.top, greaterThanOrEqualTo(bar.bottom));
    expect(photo.bottom, lessThanOrEqualTo(footer.top));
    expect(photo.center.dy, closeTo((bar.bottom + footer.top) / 2, 0.01));
    expect(
      find.bySemanticsLabel('Photo 1 of 3, added by Sam, Sun, Oct 18 · 6 AM'),
      findsOneWidget,
    );
  });

  testWidgets('it is dark while the phone is light', (tester) async {
    await pumpOpenPhoto(tester);
    final under = tester.element(find.byType(Scaffold).last);
    final open = tester.element(find.byType(PhotoViewerView));
    expect(Theme.of(under).brightness, Brightness.light);
    expect(Theme.of(open).brightness, Brightness.dark);
    expect(open.colors.bg, AppTheme.dark.extension<AppColors>()!.bg);
  });

  testWidgets('its words are drawn as the app draws words, on a see-through '
      'page', (tester) async {
    await pumpOpenPhoto(tester);
    // With no ground of its own a screen's words come out underlined.
    for (final words in ['1 of 3', 'Sam', 'Save']) {
      final style = DefaultTextStyle.of(tester.element(find.text(words))).style;
      expect(style.decoration, isNot(TextDecoration.underline), reason: words);
    }
    final route = ModalRoute.of(tester.element(find.byType(PhotoViewerView)))!;
    expect(route.opaque, isFalse);
  });

  testWidgets('your own photo says You', (tester) async {
    await pumpOpenPhoto(tester, id: 'b');
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Sun, Oct 18 · 5:42 AM'), findsOneWidget);
  });

  testWidgets('it grows out of its tile, and the controls fade in after', (
    tester,
  ) async {
    final kit = await pumpPhotoGrid(tester);
    final tile = tester.getRect(tileOf(kit, 'b'));
    await tester.tap(tileOf(kit, 'b'));
    await tester.pump();
    await tester.pump();
    // The first frame: the photo is on its tile.
    expect(pictures, findsNWidgets(2));
    expect(
      tester.getRect(pictures.last),
      rectMoreOrLessEquals(tile, epsilon: 0.01),
    );
    expect(controlsShown(tester), 0);

    await tester.pump(AppDurations.durationBase ~/ 3);
    final growing = tester.getRect(pictures.last);
    expect(growing.width, inExclusiveRange(tile.width, 389));
    expect(controlsShown(tester), 0);

    await tester.pump(AppDurations.durationBase);
    // There: the page shows it, and the controls start to fade in.
    expect(pictures, findsOneWidget);
    expect(tester.getRect(pictures).width, closeTo(390, 0.01));
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(controlsShown(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(controlsShown(tester), 1);
  });

  testWidgets('a swipe goes to the next photo and back', (tester) async {
    await pumpOpenPhoto(tester);
    await tester.drag(find.byType(PhotoPager), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    await tester.drag(find.byType(PhotoPager), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text('Jordan'), findsOneWidget);
    await tester.drag(find.byType(PhotoPager), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('one tap hides the controls, and another brings them back', (
    tester,
  ) async {
    await pumpOpenPhoto(tester);
    await tester.tap(pictures);
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(controlsShown(tester), 0);
    // Hidden, they can't be pressed.
    await tester.tap(find.bySemanticsLabel('Close'), warnIfMissed: false);
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(viewer, findsOneWidget);
  });

  testWidgets('the controls come back on the next tap', (tester) async {
    await pumpOpenPhoto(tester);
    await tester.tap(pictures);
    await tester.pumpAndSettle(kDoubleTapTimeout);
    await tester.tap(pictures);
    await tester.pumpAndSettle(kDoubleTapTimeout);
    expect(controlsShown(tester), 1);
  });

  testWidgets('a double tap zooms in where it was tapped, the controls go, '
      'and it zooms back out', (tester) async {
    await pumpOpenPhoto(tester);
    final rest = tester.getRect(pictures);
    Future<void> doubleTap() async {
      await tester.tapAt(rest.center);
      await tester.pump(kDoubleTapMinTime);
      await tester.tapAt(rest.center);
      await tester.pumpAndSettle();
    }

    await doubleTap();
    final zoomed = tester.getRect(pictures);
    expect(zoomed.width, closeTo(390 * 2.2, 0.01));
    expect(zoomed.center.dx, closeTo(rest.center.dx, 0.01));
    expect(zoomed.center.dy, closeTo(rest.center.dy, 0.01));
    expect(controlsShown(tester), 0);

    // Zoomed, a drag moves the photo: the pages hold and it doesn't close.
    await tester.drag(find.byType(PhotoPager), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    await tester.drag(find.byType(PhotoPager), const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(viewer, findsOneWidget);

    await doubleTap();
    expect(tester.getRect(pictures), rectMoreOrLessEquals(rest, epsilon: 0.01));
    expect(controlsShown(tester), 1);
  });

  testWidgets('Close lands it back on its tile', (tester) async {
    final kit = await pumpOpenPhoto(tester);
    final tile = tester.getRect(tileOf(kit, 'a'));
    final rest = tester.getRect(pictures);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await tester.pump();
    expect(pictures, findsNWidgets(2));
    expect(
      tester.getRect(pictures.last),
      rectMoreOrLessEquals(rest, epsilon: 0.01),
    );
    await tester.pump(AppDurations.durationBase ~/ 2);
    final onItsWay = tester.getRect(pictures.last);
    expect(onItsWay.width, inExclusiveRange(tile.width, rest.width));
    await tester.pump(
      AppDurations.durationBase ~/ 2 - const Duration(milliseconds: 1),
    );
    final nearlyHome = tester.getRect(pictures.last);
    expect((nearlyHome.center - tile.center).distance, lessThan(2));
    expect(nearlyHome.width, closeTo(tile.width, 2));
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('swiped to another photo, it closes into that photo\'s tile', (
    tester,
  ) async {
    final kit = await pumpOpenPhoto(tester);
    await tester.drag(find.byType(PhotoPager), const Offset(-300, 0));
    await tester.pumpAndSettle();
    final tile = tester.getRect(tileOf(kit, 'b'));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await tester.pump(
      AppDurations.durationBase - const Duration(milliseconds: 1),
    );
    expect(
      (tester.getRect(pictures.last).center - tile.center).distance,
      lessThan(2),
    );
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('the phone\'s back closes it the same way', (tester) async {
    final kit = await pumpOpenPhoto(tester);
    final tile = tester.getRect(tileOf(kit, 'a'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(pictures, findsNWidgets(2));
    expect(
      tester.getRect(pictures.last).width,
      inExclusiveRange(tile.width, 389),
    );
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('pulled down it follows the finger and gets smaller, and let '
      'go it carries on into its tile in one move', (tester) async {
    final kit = await pumpOpenPhoto(tester);
    final tile = tester.getRect(tileOf(kit, 'a'));
    final rest = tester.getRect(pictures);
    final finger = await tester.startGesture(rest.center);
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(12, 80));
    await tester.pump();
    final near = tester.getRect(pictures.last);
    expect(near.center.dy, greaterThan(rest.center.dy + 70));
    expect(near.center.dx, closeTo(rest.center.dx + 12, 0.01));
    expect(near.width, lessThan(rest.width));
    await tester.pump(AppDurations.durationFast);
    expect(controlsShown(tester), 0);

    await finger.moveBy(const Offset(0, 120));
    await tester.pump();
    final far = tester.getRect(pictures.last);
    expect(far.width, lessThan(near.width));

    await finger.up();
    await tester.pump();
    await tester.pump();
    // One move: the first frame after letting go is where the finger left
    // it, not back at full size, and it only gets smaller from there.
    var last = tester.getRect(pictures.last);
    expect(last.width, closeTo(far.width, 0.5));
    expect((last.center - far.center).distance, lessThan(0.5));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(AppDurations.durationBase ~/ 21);
      final now = tester.getRect(pictures.last);
      expect(now.width, lessThanOrEqualTo(last.width + 0.01));
      last = now;
    }
    expect((last.center - tile.center).distance, lessThan(4));
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('a short, slow pull settles back', (tester) async {
    await pumpOpenPhoto(tester);
    final rest = tester.getRect(pictures);
    final finger = await tester.startGesture(rest.center);
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(tester.getRect(pictures.last).width, lessThan(rest.width));
    await finger.up();
    await tester.pumpAndSettle();
    expect(viewer, findsOneWidget);
    expect(pictures, findsOneWidget);
    expect(tester.getRect(pictures), rectMoreOrLessEquals(rest, epsilon: 0.01));
    expect(controlsShown(tester), 1);
  });

  testWidgets('a flick down closes it from a short way', (tester) async {
    await pumpOpenPhoto(tester);
    await tester.fling(find.byType(PhotoPager), const Offset(0, 60), 1500);
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
  });

  testWidgets('someone else removes it while it is open: it closes and the '
      'screen under says so', (tester) async {
    final kit = await pumpOpenPhoto(tester);
    kit.photos.byEvent = {
      kit.eventId: [kit.list[1], kit.list[2]],
    };
    kit.photos.heard(null);
    await pumpFor(tester, AppDurations.durationBase * 2);
    expect(viewer, findsNothing);
    expect(toast('That photo was just removed'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a photo added while it is open leaves it on its own photo', (
    tester,
  ) async {
    final kit = await pumpOpenPhoto(tester, id: 'b');
    kit.photos.byEvent = {
      kit.eventId: [
        ...kit.list.take(1),
        kit.list[1].copyAt('new', kit.eventId),
        ...kit.list.skip(1),
      ],
    };
    kit.photos.heard(kit.eventId);
    await tester.pumpAndSettle();
    expect(find.text('3 of 4'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });

  group('with Reduce Motion on', () {
    setUp(() {
      TestWidgetsFlutterBinding
          .instance
          .platformDispatcher
          .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    });
    tearDown(
      () => TestWidgetsFlutterBinding.instance.platformDispatcher
          .clearAccessibilityFeaturesTestValue(),
    );

    testWidgets('it crossfades in place, in the fast time', (tester) async {
      final kit = await pumpPhotoGrid(tester);
      await tester.tap(tileOf(kit, 'a'));
      await tester.pump();
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      // Nothing flies: the one drawing is the page's, at its full size.
      expect(pictures, findsOneWidget);
      expect(tester.getRect(pictures).width, closeTo(390, 0.01));
      await tester.pump(AppDurations.durationFast);
      await tester.pump(AppDurations.durationFast);
      expect(controlsShown(tester), 1);

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(pictures, findsOneWidget);
      expect(tester.getRect(pictures).width, closeTo(390, 0.01));
      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(viewer, findsNothing);
    });

    testWidgets('a pull down closes it without the photo following', (
      tester,
    ) async {
      await pumpOpenPhoto(tester);
      final rest = tester.getRect(pictures);
      final finger = await tester.startGesture(rest.center);
      await finger.moveBy(const Offset(0, 30));
      await finger.moveBy(const Offset(0, 150));
      await tester.pump();
      expect(pictures, findsOneWidget);
      expect(
        tester.getRect(pictures),
        rectMoreOrLessEquals(rest, epsilon: 0.01),
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
    });
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('holds on the ${phone.name} at $scale times the text', (
        tester,
      ) async {
        await pumpOpenPhoto(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        final screen = Offset.zero & phone.size;
        for (final part in [
          find.bySemanticsLabel('Close'),
          find.bySemanticsLabel('More'),
          find.text('Sam'),
          find.widgetWithText(PhotoOpenButton, 'Save'),
          find.widgetWithText(PhotoOpenButton, 'Share'),
        ]) {
          final rect = tester.getRect(part);
          expect(
            screen.contains(rect.topLeft) &&
                screen.contains(rect.bottomRight - const Offset(0.01, 0.01)),
            isTrue,
            reason: '$part at $rect',
          );
        }
        // The photo keeps its shape in the room that is left.
        final photo = tester.getRect(pictures);
        if (photo.height > 0) {
          expect(photo.width / photo.height, closeTo(4 / 3, 0.01));
        }
        final bar = tester.getRect(find.byType(PhotoOpenTopBar));
        final footer = tester.getRect(find.byType(PhotoOpenFooter));
        expect(photo.top, greaterThanOrEqualTo(bar.bottom - 0.01));
        expect(photo.bottom, lessThanOrEqualTo(footer.top + 0.01));
        // The two buttons share the row evenly.
        expect(
          tester.getSize(find.widgetWithText(PhotoOpenButton, 'Save')).width,
          tester.getSize(find.widgetWithText(PhotoOpenButton, 'Share')).width,
        );
      });
    }
  }
}

extension on EventPhoto {
  /// A new photo by the same person, a minute later.
  EventPhoto copyAt(String id, String eventId) => EventPhoto(
    id: id,
    eventId: eventId,
    userId: userId,
    width: width,
    height: height,
    addedAt: addedAt.add(const Duration(minutes: 1)),
  );
}
