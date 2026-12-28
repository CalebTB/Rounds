// Making a collage (photos-2 Part B; the plan's Builds 3 and "Done when":
// "a collage of one to six photos looks right in each layout"): picking up
// to six, the three layouts, sharing, and the ways out.
import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/collage_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/collage/collage_flight.dart';
import 'package:rounds/features/photos/collage/collage_layout.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/event/event_photos_states.dart';

import 'collage_kit.dart';

void main() {
  group('picking', () {
    testWidgets('V2CollagePick: each tap numbers a photo, and Next waits '
        'for the first', (tester) async {
      await CollageBench.open(tester);
      expect(find.text(strings.collagePicked(0, 6)), findsOneWidget);
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      expect(picture, findsNothing);

      await pick(tester, ['p3', 'p1', 'p5', 'p2']);
      expect(find.text(strings.collagePicked(4, 6)), findsOneWidget);
      expect(
        [
          for (final id in ['p3', 'p1', 'p5', 'p2']) numberOn(tester, id),
        ],
        [1, 2, 3, 4],
      );
      expect(numberOn(tester, 'p4'), isNull);

      await pick(tester, ['p1']);
      expect(numberOn(tester, 'p1'), isNull);
      expect(numberOn(tester, 'p5'), 2);
      expect(numberOn(tester, 'p2'), 3);
    });

    testWidgets('V2CollagePickFull: with six the rest wait until one is '
        'taken out', (tester) async {
      await CollageBench.open(tester);
      await pick(tester, ['p1', 'p2', 'p3', 'p4', 'p5', 'p6']);
      expect(find.text(strings.collagePickedAll(6, 6)), findsOneWidget);
      await tester.tap(tileOf('p7'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(numberOn(tester, 'p7'), isNull);

      await pick(tester, ['p2', 'p7']);
      expect(numberOn(tester, 'p7'), 6);
      expect(numberOn(tester, 'p3'), 2);
    });

    testWidgets('a screen reader hears whose photo it is, whether it is '
        'picked, and its number', (tester) async {
      final handle = tester.ensureSemantics();
      await CollageBench.open(tester);
      final sams = strings.photosEventPhoto('Sam');
      await pick(tester, ['p1', 'p2', 'p3', 'p4', 'p5', 'p6']);
      expect(
        tester.getSemantics(tileOf('p1')),
        isSemantics(
          label: strings.collagePhotoPicked(sams, 1),
          hasCheckedState: true,
          isChecked: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(tileOf('p2')).getSemanticsData().label,
        strings.collagePhotoPicked(strings.photosEventPhotoYours, 2),
      );
      expect(
        tester.getSemantics(tileOf('p7')),
        isSemantics(
          label: sams,
          hasCheckedState: true,
          isChecked: false,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('Cancel leaves', (tester) async {
      await CollageBench.open(tester);
      await pick(tester, ['p1']);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      expect(collageScreen, findsNothing);
    });
  });

  group('laying out', () {
    testWidgets('V2CollageGrid, V2CollageBig, V2CollagePrints: the photos '
        'in the order picked, in each layout', (tester) async {
      await CollageBench.open(tester);
      await pick(tester, ['p4', 'p1', 'p2']);
      await next(tester);
      expect(shownIn(tester).layout, CollageLayout.grid);
      expect(
        [for (final photo in shownIn(tester).photos) photo.id],
        ['p4', 'p1', 'p2'],
      );
      expect([
        for (final photo in shownIn(tester).photos) photo.image,
      ], everyElement(isNotNull));
      expect(shownIn(tester).words.title, 'Bonfire night');
      expect(shownIn(tester).words.day, 'October 17, 2026');
      expect(shownIn(tester).words.mark, 'rounds');

      await tester.tap(find.text(strings.collageLayoutBig));
      await tester.pumpAndSettle();
      expect(shownIn(tester).layout, CollageLayout.big);
      await tester.tap(find.text(strings.collageLayoutPrints));
      await tester.pumpAndSettle();
      expect(shownIn(tester).layout, CollageLayout.prints);
    });

    testWidgets('a screen reader hears the collage and the layout picked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await CollageBench.open(tester);
      await pick(tester, ['p4', 'p1']);
      await next(tester);
      expect(
        find.bySemanticsLabel(strings.collageLabel(2, 'Bonfire night')),
        findsOneWidget,
      );
      // The grid behind it isn't heard.
      expect(find.semantics.byLabel(strings.collagePicked(2, 6)), findsNothing);
      Tristate selected(String layout) => tester
          .getSemantics(find.text(layout))
          .getSemanticsData()
          .flagsCollection
          .isSelected;
      expect(selected(strings.collageLayoutGrid), Tristate.isTrue);
      await tester.tap(find.text(strings.collageLayoutBig));
      await tester.pumpAndSettle();
      expect(selected(strings.collageLayoutGrid), Tristate.isFalse);
      expect(selected(strings.collageLayoutBig), Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('back keeps the picks and the layout, and the phone\'s own '
        'back does the same', (tester) async {
      await CollageBench.open(tester);
      await pick(tester, ['p4', 'p1']);
      await next(tester);
      await tester.tap(find.text(strings.collageLayoutPrints));
      await tester.pumpAndSettle();

      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(picture, findsNothing);
      expect(numberOn(tester, 'p4'), 1);
      expect(numberOn(tester, 'p1'), 2);

      await pick(tester, ['p2']);
      await next(tester);
      expect(shownIn(tester).layout, CollageLayout.prints);
      expect(shownIn(tester).photos, hasLength(3));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(collageScreen, findsOneWidget);
      expect(picture, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(collageScreen, findsNothing);
    });

    testWidgets('a photo taken off the event leaves the collage; the last '
        'one leads back to picking', (tester) async {
      final bench = await CollageBench.open(tester);
      await pick(tester, ['p4', 'p1']);
      await next(tester);
      await bench.nowOnly(tester, ['p1', 'p2', 'p3']);
      expect([for (final photo in shownIn(tester).photos) photo.id], ['p1']);
      await bench.nowOnly(tester, ['p2', 'p3']);
      expect(picture, findsNothing);
      expect(find.text(strings.collagePicked(0, 6)).hitTestable(), findsOne);
      await pick(tester, ['p2']);
      expect(numberOn(tester, 'p2'), 1);
    });
  });

  group('Motion 58', () {
    testWidgets('the picked photos glide from their tiles into the collage, '
        'and back', (tester) async {
      await CollageBench.open(tester);
      await pick(tester, ['p1', 'p5']);
      final tile = tester.getRect(tileOf('p5'));
      await tester.tap(nextButton);
      await tester.pump();
      await tester.pump();
      CollageFlight flight() => tester.widget(find.byType(CollageFlight));
      expect(flight().at, 0);
      final way = flight().ways[1];
      expect(way.id, 'p5');
      expect(way.number, 2);
      expect(way.tile.box, rectMoreOrLessEquals(tile, epsilon: .5));
      // It is drawn once: not in the collage too.
      expect(shownIn(tester).photosAway, isTrue);

      await tester.pump(AppDurations.durationFast);
      expect(flight().at, inExclusiveRange(0, 1));
      await tester.pump(AppDurations.durationBase);
      await tester.pump();
      expect(find.byType(CollageFlight), findsNothing);
      expect(shownIn(tester).photosAway, isFalse);
      expect(tester.getRect(picture).contains(way.place.box.center), isTrue);

      await tester.tap(backButton);
      await tester.pump();
      await tester.pump();
      expect(flight().at, 1);
      expect(
        flight().ways[1].tile.box,
        rectMoreOrLessEquals(tile, epsilon: .5),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CollageFlight), findsNothing);
      expect(picture, findsNothing);
    });

    testWidgets('a picked photo scrolled out of sight fades in where it '
        'belongs', (tester) async {
      await CollageBench.open(tester, count: 40);
      await pick(tester, ['p1', 'p8']);
      // The first row is just over the top: built still, but not seen.
      await tester.drag(tileOf('p8'), const Offset(0, -160));
      await tester.pumpAndSettle();
      await tester.tap(nextButton);
      await tester.pump();
      await tester.pump();
      final ways = tester
          .widget<CollageFlight>(find.byType(CollageFlight))
          .ways;
      expect(ways[0].tile.shown, 0);
      expect(ways[0].tile.box, ways[0].place.box);
      expect(ways[1].tile.shown, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('with Reduce Motion on the pages crossfade and nothing '
        'flies', (tester) async {
      reduceMotion(tester);
      await CollageBench.open(tester);
      await pick(tester, ['p1', 'p5']);
      await tester.tap(nextButton);
      await tester.pump();
      await tester.pump();
      expect(find.byType(CollageFlight), findsNothing);
      await tester.pumpAndSettle();
      expect(shownIn(tester).photosAway, isFalse);
      expect(shareButton.hitTestable(), findsOneWidget);
      await tester.tap(find.text(strings.collageLayoutBig));
      await tester.pumpAndSettle();
      expect(shownIn(tester).layout, CollageLayout.big);
    });
  });

  group('sharing', () {
    testWidgets('V2CollageShare: the finished picture goes to the phone\'s '
        'share sheet under the event\'s name', (tester) async {
      final bench = await CollageBench.open(tester);
      await pick(tester, ['p6', 'p2', 'p3']);
      await next(tester);
      await tester.tap(find.text(strings.collageLayoutBig));
      await tester.pumpAndSettle();
      await tester.tap(shareButton);
      await tester.pumpAndSettle();

      final made = bench.written.single;
      expect(made.layout, CollageLayout.big);
      expect(made.photos, ['p6', 'p2', 'p3']);
      expect(made.words.title, 'Bonfire night');
      expect(bench.share.photos, {
        'Bonfire night collage.jpg': CollageBench.file,
      });
      expect(bench.share.origins.single, tester.getRect(shareButton));
      // Still here, to share again.
      expect(shareButton.hitTestable(), findsOneWidget);
    });

    testWidgets('a photo that can\'t be read says so, and Try again shares '
        'once it can', (tester) async {
      final bench = await CollageBench.open(tester);
      final path = bench.world.photos.byEvent[bench.eventId]![1].path;
      bench.pictures.broken.add(path);
      await pick(tester, ['p1', 'p2']);
      await next(tester);
      await tester.tap(shareButton);
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(bench.written, isEmpty);
      expect(bench.share.photos, isEmpty);
      expect(find.text(strings.collageFailed), findsOneWidget);

      bench.pictures.broken.clear();
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(bench.written.single.photos, ['p1', 'p2']);
      expect(bench.share.photos, hasLength(1));
    });

    testWidgets('Back leaves a picture that is still waiting for a photo, '
        'which never opens the share sheet later', (tester) async {
      final bench = await CollageBench.open(tester);
      final path = bench.world.photos.byEvent[bench.eventId]![1].path;
      final arrives = bench.pictures.holds[path] = Completer<void>();
      await pick(tester, ['p1', 'p2']);
      await next(tester);
      await tester.tap(shareButton);
      await tester.pump();
      expect(tester.widget<AppButton>(shareButton).loading, isTrue);
      // A second tap asks for nothing more.
      await tester.tap(shareButton, warnIfMissed: false);
      await tester.pump(const Duration(minutes: 1));

      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(picture, findsNothing);
      expect(numberOn(tester, 'p2'), 2);
      arrives.complete();
      await tester.pumpAndSettle();
      expect(bench.share.photos, isEmpty);
      expect(find.text(strings.collageFailed), findsNothing);

      await next(tester);
      expect(tester.widget<AppButton>(shareButton).loading, isFalse);
      await tester.tap(shareButton);
      await tester.pumpAndSettle();
      expect(bench.share.photos, hasLength(1));
    });

    testWidgets('a photo removed while the picture is being made isn\'t in '
        'it', (tester) async {
      final bench = await CollageBench.open(tester);
      final path = bench.world.photos.byEvent[bench.eventId]![1].path;
      final arrives = bench.pictures.holds[path] = Completer<void>();
      await pick(tester, ['p1', 'p2', 'p3']);
      await next(tester);
      await tester.tap(shareButton);
      await tester.pump();
      nowHas(
        bench.world,
        bench.eventId,
        [...bench.world.photos.byEvent[bench.eventId]!]..removeAt(0),
      );
      bench.world.photos.heard(bench.eventId);
      await tester.pump(const Duration(seconds: 1));
      arrives.complete();
      await tester.pumpAndSettle();
      expect(bench.written.single.photos, ['p2', 'p3']);
      expect(bench.share.photos, hasLength(1));
    });

    testWidgets('a share sheet that won\'t open says so', (tester) async {
      final bench = await CollageBench.open(tester);
      bench.share.error = Exception('no sheet');
      await pick(tester, ['p1']);
      await next(tester);
      await tester.tap(shareButton);
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(find.text(strings.collageFailed), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));
    });
  });

  group('before there is anything to pick', () {
    testWidgets('loading, then the photos', (tester) async {
      late SlowEventPhotos slow;
      await CollageBench.open(
        tester,
        settle: false,
        photos: (from) =>
            slow = SlowEventPhotos(from)..photosHold = Completer<void>(),
      );
      expect(find.byType(EventPhotosLoading), findsOneWidget);
      expect(cancelButton, findsOneWidget);
      slow.photosHold!.complete();
      await tester.pumpAndSettle();
      expect(find.text(strings.collagePicked(0, 6)), findsOneWidget);
    });

    testWidgets('failing, then Try again', (tester) async {
      late SlowEventPhotos slow;
      await CollageBench.open(
        tester,
        photos: (from) =>
            slow = SlowEventPhotos(from)
              ..photosFailure = EventPhotoFailureKind.offline,
      );
      expect(find.byType(EventPhotosError), findsOneWidget);
      slow.photosFailure = null;
      await tester.tap(
        find.descendant(
          of: find.byType(EventPhotosError),
          matching: find.byType(AppButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.collagePicked(0, 6)), findsOneWidget);
    });

    testWidgets('the event\'s last photo gone while it is open', (
      tester,
    ) async {
      final bench = await CollageBench.open(tester, count: 1);
      await pick(tester, ['p1']);
      await bench.nowOnly(tester, []);
      expect(find.byType(EventPhotosEmpty), findsOneWidget);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      expect(collageScreen, findsNothing);
    });
  });

  test('six is the most in one collage', () => expect(CollageAmounts.most, 6));
}
