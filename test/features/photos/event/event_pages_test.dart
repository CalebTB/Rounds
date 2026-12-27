// The event's two pages, Details and Photos (Motion 60; photos-1 Part B;
// the plan's "Done when" 8): "Swiping and tapping the switch both change
// page, a swipe from the left edge still goes back, and a free group's
// upcoming event looks as it does today."
import 'dart:async';

import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/photos/event/event_pages.dart';
import 'package:rounds/core/theme/event_pages_amounts.dart';
import 'package:rounds/features/photos/event/event_pages_bar.dart';
import 'package:rounds/features/photos/event/event_photos_page.dart';
import 'package:rounds/features/photos/event/event_photos_states.dart';
import 'package:rounds/features/photos/event/photo_ring.dart';

import '../../../support/app_harness.dart';
import '../../../support/real_font.dart';
import '../../../support/router_path.dart';
import 'event_photos_kit.dart';

/// Bonfire night, over, with 30 photos from Sam and Jordan: enough to
/// scroll.
(EventWorld, String) _bonfire() =>
    photosWorld(photos: (id) => photosFrom(id, 30, [sam, jordan]));

Finder get _photosHalf => switchHalf(strings.photosEventPageCount(30));
Finder get _detailsHalf => switchHalf(strings.photosEventDetails);

/// The event is its Details alone: no switch, no Photos page away to the
/// side, and a swipe across it turns nothing.
Future<void> _expectOnePage(WidgetTester tester) async {
  void expectDetailsAlone() {
    expect(onEvent(find.text('Bonfire night')), findsOneWidget);
    expect(pageSwitch, findsNothing);
    expect(find.byType(EventPages), findsNothing);
    expect(find.byType(EventPagesBar), findsNothing);
    expect(find.byType(EventPhotosPage, skipOffstage: false), findsNothing);
    expect(onEvent(find.textContaining('Rounds+')), findsNothing);
  }

  expectDetailsAlone();
  await tester.drag(onEvent(find.text('Bonfire night')), const Offset(-250, 0));
  await tester.pumpAndSettle();
  expectDetailsAlone();
}

/// How far across the screen the Photos page sits, away or not.
double _photosLeft(WidgetTester tester) =>
    tester.getTopLeft(find.byType(EventPhotosPage, skipOffstage: false)).dx;

/// The light taps the phone has given.
List<String> _taps(WidgetTester tester) {
  final taps = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        taps.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return taps;
}

/// The + in the top bar once the heading has folded away.
Finder get _barAdd => onEvent(
  find.byWidgetPredicate(
    (widget) =>
        widget is AppIconButton &&
        widget.semanticLabel == strings.photosEventAddPhotos,
  ),
);

/// The event's name in the top bar, once the heading has folded away.
Finder get _barName => find.descendant(
  of: onEvent(find.byType(EventPagesBar)),
  matching: find.text('Bonfire night'),
);

void main() {
  setUpAll(loadRoboto);

  group('the switch', () {
    testWidgets('an event in a group with Rounds+ opens on Details, with '
        'the switch under its heading: Details, and Photos with how many', (
      tester,
    ) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);

      expect(pageSwitch, findsOneWidget);
      expect(_detailsHalf, findsOneWidget);
      expect(_photosHalf, findsOneWidget);
      expectOnDetails(tester);
      // One heading, over both pages.
      expect(onEvent(find.text('Bonfire night')), findsOneWidget);
      expect(
        tester.getTopLeft(pageSwitch).dy,
        greaterThan(
          tester.getBottomLeft(onEvent(find.text('Bonfire night'))).dy,
        ),
      );
    });

    testWidgets('with no photos the Photos half has no number', (tester) async {
      final (world, id) = photosWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expect(switchHalf(strings.photosEventPage), findsOneWidget);
    });

    testWidgets('tapping Photos turns to it, and Details turns back, with '
        'a light tap each time', (tester) async {
      final (world, id) = _bonfire();
      final taps = _taps(tester);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);

      await tester.tap(_photosHalf);
      await tester.pump();
      // The pages slide: half way, the Photos page is part of the way in.
      await tester.pump(AppDurations.durationBase ~/ 2);
      final width = tester.getSize(find.byType(EventPages)).width;
      expect(_photosLeft(tester), inExclusiveRange(0, width));
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(_photosLeft(tester), 0);
      expect(taps, ['HapticFeedbackType.lightImpact']);

      await tester.tap(_detailsHalf);
      await tester.pumpAndSettle();
      expectOnDetails(tester);
      expect(taps, hasLength(2));

      // The half already showing does nothing.
      await tester.tap(_detailsHalf);
      await tester.pumpAndSettle();
      expectOnDetails(tester);
      expect(taps, hasLength(2));
    });

    testWidgets('a screen reader hears two pages to choose from, and which '
        'one is showing', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final handle = tester.ensureSemantics();

      expect(
        find.bySemanticsLabel(strings.photosEventPagesLabel),
        findsOneWidget,
      );
      SemanticsNode half(String label) =>
          tester.getSemantics(find.bySemanticsLabel(label));
      final details = half(strings.photosEventDetails);
      final photos = half(strings.photosEventPageCount(30));
      expect(details.flagsCollection.isSelected, Tristate.isTrue);
      expect(photos.flagsCollection.isSelected, Tristate.isFalse);

      await tester.tap(_photosHalf);
      await tester.pumpAndSettle();
      expect(
        half(strings.photosEventPageCount(30)).flagsCollection.isSelected,
        Tristate.isTrue,
      );
      handle.dispose();
    });
  });

  group('swiping', () {
    testWidgets('the pages follow the finger; past half way they turn, '
        'and short of it they spring back', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final width = tester.getSize(find.byType(EventPages)).width;
      final middle = tester.getCenter(find.byType(EventPages));

      // A short pull, let go slowly: back to Details.
      var finger = await tester.startGesture(middle);
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-70, 0));
      await tester.pump();
      final followed = _photosLeft(tester);
      expect(followed, lessThan(width));
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump();
      expect(_photosLeft(tester), closeTo(followed - 40, 1));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expectOnDetails(tester);

      // Past half way, let go slowly: Photos.
      finger = await tester.startGesture(middle);
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(Offset(-width * 0.6, 0));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expectOnPhotos(tester);

      // And the other way.
      finger = await tester.startGesture(middle);
      await finger.moveBy(const Offset(30, 0));
      await finger.moveBy(Offset(width * 0.6, 0));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expectOnDetails(tester);
    });

    testWidgets('a flick turns the page however short', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final middle = tester.getCenter(find.byType(EventPages));

      await tester.flingFrom(middle, const Offset(-80, 0), 1500);
      await tester.pumpAndSettle();
      expectOnPhotos(tester);

      await tester.flingFrom(middle, const Offset(80, 0), 1500);
      await tester.pumpAndSettle();
      expectOnDetails(tester);
    });

    testWidgets('at either end the pages give a quarter of the pull and '
        'come back', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final middle = tester.getCenter(find.byType(EventPages));
      final rest = tester.getTopLeft(detailsPage).dx;

      final finger = await tester.startGesture(middle);
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      final start = tester.getTopLeft(detailsPage).dx;
      await finger.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(
        tester.getTopLeft(detailsPage).dx - start,
        closeTo(100 * EventPagesAmounts.endGive, 1),
      );
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expectOnDetails(tester);
      expect(tester.getTopLeft(detailsPage).dx, rest);
    });

    testWidgets('scrolling up and down doesn’t turn the page', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      await tester.drag(photosPage, const Offset(20, -300));
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(_photosLeft(tester), 0);
    });

    testWidgets('a swipe from the left edge still goes back, from either '
        'page, and turns no page', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);

      for (final onPhotos in [false, true]) {
        await openEvent(tester, id);
        if (onPhotos) {
          await tester.tap(_photosHalf);
          await tester.pumpAndSettle();
        }
        final page = pagesOf(tester).page.value;
        final finger = await tester.startGesture(const Offset(2, 400));
        await finger.moveBy(const Offset(40, 0));
        await finger.moveBy(const Offset(160, 0));
        await tester.pump();
        // The whole screen follows the finger, not the pages inside it.
        expect(
          tester.getTopLeft(find.byType(EventScreen)).dx,
          greaterThan(100),
        );
        expect(pagesOf(tester).page.value, page);
        expect(pagesOf(tester).at, page.toDouble());
        await finger.moveBy(const Offset(150, 0));
        await finger.up();
        await tester.pumpAndSettle();
        expect(find.byType(EventScreen), findsNothing);
        expect(routerPath(tester), AppRoutes.events);
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('who has two pages', () {
    for (final upcoming in [true, false]) {
      final when = upcoming ? 'upcoming' : 'past';
      testWidgets('a free group’s $when event has no Photos page: no switch, '
          'and a swipe does nothing', (tester) async {
        final (world, id) = photosWorld(pass: neverPlus, upcoming: upcoming);
        await pumpPhotos(tester, world);
        await openEvent(tester, id);
        await _expectOnePage(tester);
      });
    }

    testWidgets('nor has a past event with no photos, once the group’s '
        'Rounds+ has ended', (tester) async {
      final (world, id) = photosWorld(pass: lapsedPlus);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await _expectOnePage(tester);
    });

    testWidgets('and once its last photo is taken away the page goes with '
        'it, back to the Details', (tester) async {
      final (world, id) = photosWorld(
        pass: lapsedPlus,
        photos: (id) => photosFrom(id, 1, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      expectOnPhotos(tester);

      world.photos
        ..byEvent = {id: const []}
        ..heard(id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _expectOnePage(tester);
    });

    testWidgets('with Rounds+, an event still to come has the two pages '
        'too', (tester) async {
      final (world, id) = photosWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expect(pageSwitch, findsOneWidget);
      expectOnDetails(tester);
    });

    testWidgets('a cancelled event with no photos has only its Details', (
      tester,
    ) async {
      final (world, id) = photosWorld(upcoming: true, cancelled: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expect(onEvent(find.text('Bonfire night')), findsOneWidget);
      expect(pageSwitch, findsNothing);
    });
  });

  group('opening on Photos', () {
    testWidgets('the album and the ask open the event on its Photos page, '
        'and Back leaves the event', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);

      expect(routerPath(tester), AppRoutes.eventPhotosOn(AppRoutes.events, id));
      expectOnPhotos(tester);
      expect(tiles, findsWidgets);

      await tester.tap(_detailsHalf);
      await tester.pumpAndSettle();
      expectOnDetails(tester);
    });

    testWidgets('while it loads it shows the Photos page’s shape, not the '
        'Details’', (tester) async {
      final (world, id) = _bonfire();
      world.events.eventHold = Completer<void>();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id, settle: false);
      await tester.pump();
      expect(find.byType(EventPhotosLoading), findsOneWidget);

      world.events.eventHold!.complete();
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(find.byType(EventPhotosLoading), findsNothing);
    });
  });

  group('the heading', () {
    testWidgets('folds away under the bar as the page scrolls, the switch '
        'stays, and the event’s name and + take the bar', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      final bar = tester.getBottomLeft(find.byType(EventPagesBar)).dy;
      final switchAt = tester.getTopLeft(pageSwitch).dy;
      expect(_barName, findsNothing);
      expect(_barAdd, findsNothing);

      // A little: the heading moves with the page.
      final finger = await tester.startGesture(tester.getCenter(photosPage));
      await finger.moveBy(const Offset(0, -30));
      await tester.pump();
      final started = tester.getTopLeft(pageSwitch).dy;
      await finger.moveBy(const Offset(0, -20));
      await tester.pump();
      expect(tester.getTopLeft(pageSwitch).dy, closeTo(started - 20, 1));
      expect(pagesOf(tester).folded.value, isFalse);
      await finger.up();
      await tester.pumpAndSettle();

      // A lot: the switch stops under the bar.
      await tester.drag(photosPage, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(pageSwitch).dy,
        closeTo(bar + EventPagesAmounts.pinnedGap, 1),
      );
      expect(pagesOf(tester).folded.value, isTrue);
      expect(_barName, findsOneWidget);
      expect(_barAdd, findsOneWidget);
      // The switch still works there.
      expect(_detailsHalf.hitTestable(), findsOneWidget);

      // Back at the top it opens again.
      await tester.drag(photosPage, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(pageSwitch).dy, closeTo(switchAt, 1));
      expect(_barName, findsNothing);
    });

    testWidgets('folded, the switch’s ground reaches up to the bar, so no '
        'photo shows between the two', (tester) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      await tester.drag(photosPage, const Offset(0, -600));
      await tester.pumpAndSettle();
      final bar = tester.getBottomLeft(find.byType(EventPagesBar)).dy;
      final switchTop = tester.getTopLeft(pageSwitch).dy;
      expect(switchTop - bar, closeTo(EventPagesAmounts.pinnedGap, 1));
      final ground = tester.element(pageSwitch).colors.bg;

      // What is drawn half way down the gap, at the middle of the screen,
      // where a photo's tile would show.
      final drawn = await tester.runAsync(() async {
        RenderObject app = tester.renderObject(find.byType(EventScreen));
        while (!app.isRepaintBoundary) {
          app = app.parent!;
        }
        final picture = await (app.debugLayer! as OffsetLayer).toImage(
          app.paintBounds,
        );
        final bytes = await picture.toByteData();
        final at = (app as RenderBox).globalToLocal(
          Offset(everydayPhone.size.width / 2, (bar + switchTop) / 2),
        );
        final first = (at.dy.floor() * picture.width + at.dx.floor()) * 4;
        return Color.fromARGB(
          bytes!.getUint8(first + 3),
          bytes.getUint8(first),
          bytes.getUint8(first + 1),
          bytes.getUint8(first + 2),
        );
      });
      expect(drawn!.toARGB32(), ground.toARGB32());
    });

    testWidgets('the + is only on Photos, and each page keeps its place', (
      tester,
    ) async {
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      final switchOpen = tester.getTopLeft(pageSwitch).dy;
      await tester.drag(photosPage, const Offset(0, -600));
      await tester.pumpAndSettle();
      final state = tester.state<ScrollableState>(
        find.descendant(of: photosPage, matching: find.byType(Scrollable)),
      );
      final place = state.position.pixels;
      expect(place, greaterThan(300));

      // Details hasn't scrolled: turning to it opens the heading again.
      await tester.tap(_detailsHalf);
      await tester.pumpAndSettle();
      expectOnDetails(tester);
      expect(tester.getTopLeft(pageSwitch).dy, closeTo(switchOpen, 1));
      expect(_barAdd, findsNothing);
      expect(_barName, findsNothing);

      // And Photos is where it was left.
      await tester.tap(_photosHalf);
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
      expect(
        tester
            .state<ScrollableState>(
              find.descendant(
                of: photosPage,
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .pixels,
        place,
      );
      expect(_barAdd, findsOneWidget);
    });

    testWidgets('someone who can’t add photos gets no + in the bar', (
      tester,
    ) async {
      final (world, id) = photosWorld(
        pass: lapsedPlus,
        photos: (id) => photosFrom(id, 30, [sam]),
      );
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      await tester.drag(photosPage, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(_barName, findsOneWidget);
      expect(_barAdd, findsNothing);
    });
  });

  group('Reduce Motion', () {
    testWidgets('the pages crossfade in place: nothing slides', (tester) async {
      reduceMotion(tester);
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);

      await tester.tap(_photosHalf);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_photosLeft(tester), 0);
      expect(tester.getTopLeft(detailsPage).dx, 0);
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
    });

    testWidgets('a swipe changes the page when the finger lets go, and '
        'nothing follows it', (tester) async {
      reduceMotion(tester);
      final (world, id) = _bonfire();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final width = tester.getSize(find.byType(EventPages)).width;

      final finger = await tester.startGesture(
        tester.getCenter(find.byType(EventPages)),
      );
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(Offset(-width * 0.6, 0));
      await tester.pump();
      expect(tester.getTopLeft(detailsPage).dx, 0);
      expect(pagesOf(tester).at, 0);
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expectOnPhotos(tester);
    });
  });

  group('the ring on the switch', () {
    testWidgets('shows before Photos while this phone’s photos go up, and '
        'leaves when they are up', (tester) async {
      final (world, id) = photosWorld(photos: (id) => photosFrom(id, 2, [sam]));
      await pumpPhotos(
        tester,
        world,
        picker: FakePhotoPicker()..several = [testPhotoBytes, testPhotoBytes],
        ids: ['k1', 'n1', 'k2', 'n2'],
      );
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      final holdOne = store.holds['finish n1'] = Completer<void>();
      final holdTwo = store.holds['finish n2'] = Completer<void>();
      Finder ring() =>
          find.descendant(of: pageSwitch, matching: find.byType(PhotoRing));
      expect(ring(), findsNothing);

      await tester.tap(onEvent(find.text(strings.photosEventAdd)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.photosEventChoose));
      await tester.pumpAndSettle();
      expect(tester.widget<PhotoRing>(ring()).filled, 0);

      world.photos.byEvent = {
        id: [
          photoOf('n1', eventId: id, userId: alex.id),
          ...photosFrom(id, 2, [sam]),
        ],
      };
      holdOne.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<PhotoRing>(ring()).filled, 0.5);
      expect(switchHalf(strings.photosEventPageCount(3)), findsOneWidget);

      world.photos.byEvent = {
        id: [
          photoOf('n2', eventId: id, userId: alex.id),
          photoOf('n1', eventId: id, userId: alex.id),
          ...photosFrom(id, 2, [sam]),
        ],
      };
      holdTwo.complete();
      await tester.pumpAndSettle();
      expect(ring(), findsNothing);
      expect(switchHalf(strings.photosEventPageCount(4)), findsOneWidget);
    });
  });
}
