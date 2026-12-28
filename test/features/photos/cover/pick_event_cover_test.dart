// The host picks an event's cover (V2EventMenuUpcoming, V2EventMenuPast,
// V2CoverPhone, V2CoverChange, V2FreeCoverChange, V2CoverPick,
// V2CoverFromEvent, V2CoverRemoved).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/collage/collage_screen.dart';
import 'package:rounds/features/photos/cover/cover_pick_mark.dart';
import 'package:rounds/features/photos/cover/cover_pick_screen.dart';
import 'package:rounds/features/photos/cover/event_cover_card.dart';
import 'package:rounds/features/photos/cover/pick_event_cover.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';

import '../../../support/app_harness.dart';
import 'cover_test_kit.dart';

final _screen = find.byType(CoverPickScreen);
Finder _photo(int at, int of) =>
    find.bySemanticsLabel(strings.eventCoverPhotoLabel(at, of));

/// Which photos are marked as picked, first to last.
List<bool> _marks(WidgetTester tester) => [
  for (final mark in tester.widgetList<CoverPickMark>(
    find.descendant(of: _screen, matching: find.byType(CoverPickMark)),
  ))
    mark.picked,
];

bool _cardHasPicture(WidgetTester tester) => tester
    .widget<PictureTopCard>(
      find.descendant(of: _screen, matching: find.byType(PictureTopCard)),
    )
    .shown;

void main() {
  group('Before the event', () {
    testWidgets('with no cover, Event cover goes straight to the phone\'s '
        'photos, and the picture is the event\'s first photo', (tester) async {
      final (world, id) = coverWorld(upcoming: true, count: 0, cover: null);
      final picker = FakePhotoPicker(photo: testPhotoBytes);
      await pumpPhotos(tester, world, picker: picker, ids: ['k1', 'n1']);
      await openEvent(tester, id);
      expectPlain(tester);

      await openFromMore(tester, strings.eventCoverTitle);
      expect(picker.asked, [PhotoSource.library]);
      expect(storeOf(tester).steps, [
        'start n1 as cover',
        'upload n1 small',
        'upload n1 photo',
        'finish n1',
      ]);
      expectCovered(tester);
      expect(switchHalf('Photos · 1'), findsOneWidget);
    });

    testWidgets('an event that can\'t be read says so, with Retry', (
      tester,
    ) async {
      final (world, id) = coverWorld(upcoming: true, count: 0, cover: null);
      final picker = FakePhotoPicker(photo: testPhotoBytes);
      await pumpPhotos(tester, world, picker: picker);
      await openEvent(tester, id);
      unawaited(
        pickEventCover(tester.element(more), eventId: 'an event that is gone'),
      );
      await frames(tester, const Duration(milliseconds: 900));
      expect(toastSaying(strings.eventCoverChangeFailed), findsOneWidget);
      expect(picker.asked, isEmpty);
    });

    testWidgets('backing out of the phone\'s photos changes nothing', (
      tester,
    ) async {
      final (world, id) = coverWorld(upcoming: true, count: 0, cover: null);
      await pumpPhotos(tester, world, picker: FakePhotoPicker());
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(storeOf(tester).steps, isEmpty);
      expectPlain(tester);
    });

    testWidgets('with a cover, the menu has the phone, the event\'s photos '
        'and Remove, which keeps the photo (V2CoverChange)', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(
        tester
            .widget<AppSheetActions>(find.byType(AppSheetActions))
            .actions
            .map((action) => (action.label, action.detail)),
        [
          ('Choose from your phone', null),
          ('Use a photo from this event', null),
          ('Remove cover', 'The photo stays in Photos'),
        ],
      );

      await tapFor(tester, find.text(strings.eventCoverRemove));
      expect(storeOf(tester).steps, ['cover $id off']);
      expect(toastSaying(strings.eventCoverRemovedStays), findsOneWidget);
      expectPlain(tester);
      expect(switchHalf('Photos · 3'), findsOneWidget);
    });

    testWidgets('in a free group the menu says nothing of the event\'s '
        'photos, or that the picture stays (V2FreeCoverChange)', (
      tester,
    ) async {
      final (world, id) = freeCoverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expectCovered(tester);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(
        tester
            .widget<AppSheetActions>(find.byType(AppSheetActions))
            .actions
            .map((action) => (action.label, action.detail)),
        [('Choose from your phone', null), ('Remove cover', null)],
      );
      await tapFor(tester, find.text(strings.eventCoverRemove));
      expect(toastSaying(strings.eventCoverRemoved), findsOneWidget);
      expectPlain(tester);
    });

    testWidgets('a group whose Rounds+ ended still changes its cover, and '
        'isn\'t told that a photo stays', (tester) async {
      final (world, id) = coverWorld(upcoming: true, pass: lapsedPlus);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(find.text(strings.eventCoverChooseEvent), findsOneWidget);
      expect(find.text(strings.eventCoverRemoveNote), findsNothing);
    });

    testWidgets('a remove that fails keeps the cover and says so, and Retry '
        'takes it off', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      storeOf(tester).fails['cover $id off'] = [EventPhotoFailureKind.offline];
      await openFromMore(tester, strings.eventCoverTitle);
      await tapFor(tester, find.text(strings.eventCoverRemove));
      expect(toastSaying(strings.eventCoverChangeFailed), findsOneWidget);
      expectCovered(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(AppToastView),
          matching: find.text(strings.toastRetry),
        ),
      );
      await tester.pumpAndSettle();
      expect(storeOf(tester).steps, ['cover $id off', 'cover $id off']);
      expectPlain(tester);
    });

    testWidgets('Use a photo from this event has no "No cover": Remove is in '
        'the menu (V2CoverFromEvent)', (tester) async {
      final (world, id) = coverWorld(upcoming: true);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(find.text(strings.eventCoverChooseEvent));
      await tester.pumpAndSettle();
      expect(_screen, findsOneWidget);
      expect(find.text(strings.eventCoverNone), findsNothing);
      expect(find.textContaining('Today'), findsOneWidget);
    });

    testWidgets('only the host has the row', (tester) async {
      final (world, id) = coverWorld(upcoming: true, me: alex);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expectCovered(tester);
      if (more.evaluate().isNotEmpty) {
        await tester.tap(more);
        await tester.pumpAndSettle();
      }
      expect(find.text(strings.eventCoverTitle), findsNothing);
    });
  });

  group('After the event (V2CoverPick)', () {
    testWidgets('the host\'s More has Event cover and Make a collage, and '
        'nobody else has a More (V2EventMenuPast)', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('Bonfire night'), findsWidgets);
      expect(
        find.text(strings.eventCoverPastMenuLine(DateTime(2026, 10, 17))),
        findsOneWidget,
      );
      expect(find.text(strings.eventCoverPastMenuNote), findsOneWidget);
      expect(
        tester
            .widget<AppSheetActions>(find.byType(AppSheetActions))
            .actions
            .map((action) => action.icon),
        [AppIcons.star, AppIcons.collage, AppIcons.repeat],
      );
      await tester.tap(find.text(strings.eventCoverMakeCollage));
      await tester.pumpAndSettle();
      expect(find.byType(CollageScreen), findsOneWidget);
    });

    testWidgets('a group whose Rounds+ ended has no Make a collage', (
      tester,
    ) async {
      final (world, id) = coverWorld(pass: lapsedPlus);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text(strings.eventCoverTitle), findsOneWidget);
      expect(find.text(strings.eventCoverMakeCollage), findsNothing);
    });

    testWidgets('a guest has no More', (tester) async {
      final (world, id) = coverWorld(me: alex);
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      expectCovered(tester);
      expect(more, findsNothing);
    });

    testWidgets('a tap picks and the card follows; nothing is saved until '
        'Done', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      final store = storeOf(tester);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(_screen, findsOneWidget);
      expect(_marks(tester), [false, true, false]);
      expect(_cardHasPicture(tester), isTrue);

      await tester.tap(_photo(3, 3));
      await tester.pumpAndSettle();
      expect(_marks(tester), [false, false, true]);
      expect(store.steps, isEmpty);

      await tapFor(tester, find.text(strings.eventCoverDone));
      expect(storeOf(tester).steps, ['cover $id p3']);
      expect(_screen, findsNothing);
      expectCovered(tester);
      expect(find.byType(AppToastView), findsNothing);
    });

    testWidgets('Cancel, and Done with nothing changed, save nothing', (
      tester,
    ) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(_photo(1, 3));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);

      await openFromMore(tester, strings.eventCoverTitle);
      expect(_marks(tester), [false, true, false]);
      await tapFor(tester, find.text(strings.eventCoverDone));
      expect(_screen, findsNothing);
      expect(storeOf(tester).steps, isEmpty);
    });

    testWidgets('No cover folds the card\'s picture, and Done takes the '
        'cover off (V2CoverPickNone)', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(find.text(strings.eventCoverNone));
      await tester.pumpAndSettle();
      expect(_marks(tester), [false, false, false]);
      expect(_cardHasPicture(tester), isFalse);

      await tapFor(tester, find.text(strings.eventCoverDone));
      expect(storeOf(tester).steps, ['cover $id off']);
      expect(toastSaying(strings.eventCoverRemovedStays), findsOneWidget);
      expectPlain(tester);
    });

    testWidgets('a save that fails stays, says so, and Retry saves it', (
      tester,
    ) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      storeOf(tester).fails['cover $id p1'] = [EventPhotoFailureKind.offline];
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(_photo(1, 3));
      await tester.pumpAndSettle();
      await tapFor(tester, find.text(strings.eventCoverDone));
      expect(_screen, findsOneWidget);
      expect(toastSaying(strings.eventCoverChangeFailed), findsOneWidget);
      expect(_marks(tester), [true, false, false]);

      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);
      expect(world.photos.byEvent[id]!.first.isCover, isTrue);
    });

    testWidgets('a picked photo removed on another phone leaves the grid, and '
        'the pick goes back to the cover', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      await tester.tap(_photo(1, 3));
      await tester.pumpAndSettle();
      expect(_marks(tester), [true, false, false]);

      world.photos
        ..drop('p1')
        ..heard(null);
      await tester.pumpAndSettle();
      expect(_marks(tester), [true, false]);
      expect(_photo(1, 2), findsOneWidget);
      await tapFor(tester, find.text(strings.eventCoverDone));
      expect(_screen, findsNothing);
      expect(storeOf(tester).steps, isEmpty);
    });

    testWidgets('the picked photo is read as selected', (tester) async {
      final handle = tester.ensureSemantics();
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await openEvent(tester, id);
      await openFromMore(tester, strings.eventCoverTitle);
      expect(tester.getSemantics(_photo(2, 3)), isSemantics(isSelected: true));
      handle.dispose();
    });
  });
}
