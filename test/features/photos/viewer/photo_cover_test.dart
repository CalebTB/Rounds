// The host makes an open photo the event's cover, or stops using it as one
// (V2PhotoMenuCover, V2PhotoMenuCovered; Motion 59 · A photo becomes the
// cover).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_screen.dart';

import '../../../support/app_harness.dart';
import '../cover/cover_test_kit.dart';
import 'photo_viewer_kit.dart' as grid;

final _viewer = find.byType(PhotoViewerScreen);

/// Opens the event's photo number [at], from 1, and its menu.
Future<void> _openMenuOf(WidgetTester tester, String id, int at) async {
  await openEventPhotos(tester, id);
  await tester.tap(tiles.at(at - 1));
  await tester.pumpAndSettle();
  await _openMenu(tester);
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel(strings.photoOpenMore));
  await tester.pumpAndSettle();
}

List<(String, String?)> _rows(WidgetTester tester) => [
  for (final action
      in tester.widget<AppSheetActions>(find.byType(AppSheetActions)).actions)
    (action.label, action.detail),
];

void main() {
  group('The menu', () {
    testWidgets('the host\'s has Make it the event cover first '
        '(V2PhotoMenuCover)', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 1);
      expect(_rows(tester).first, (strings.eventCoverMake, null));
      expect(find.text(strings.eventCoverIs), findsNothing);
    });

    testWidgets('on the cover it says so, and offers to stop '
        '(V2PhotoMenuCovered)', (tester) async {
      final (world, id) = coverWorld();
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 2);
      expect(_rows(tester).first, (strings.eventCoverStop, null));
      expect(_rows(tester).last, (
        strings.photoOpenRemove,
        strings.eventCoverGoesToo,
      ));
      expect(find.text(strings.eventCoverIs), findsOneWidget);
    });

    testWidgets('nobody else\'s has it', (tester) async {
      final (world, id) = coverWorld(me: alex);
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 1);
      expect(find.text(strings.eventCoverMake), findsNothing);
      expect(find.text(strings.eventCoverStop), findsNothing);
    });

    testWidgets('nor the host\'s on a cancelled event', (tester) async {
      final (world, id) = coverWorld(upcoming: true, cancelled: true);
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 1);
      expect(find.text(strings.eventCoverMake), findsNothing);
    });
  });

  group('Making it the cover', () {
    testWidgets('it flies to the top of the event, which has its room there '
        'under it, and stays there', (tester) async {
      final (world, id) = coverWorld(cover: null);
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 1);
      final store = storeOf(tester);
      await tester.tap(find.text(strings.eventCoverMake));
      await tester.pump();
      await tester.pump();
      await frames(tester, AppDurations.durationBase * 0.5);
      expect(store.steps, ['cover $id p1']);
      expect(coverOpen(tester), 1);
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expectCovered(tester);
      expectOnPhotos(tester);
    });

    testWidgets('with Reduce Motion on it fades to the event instead', (
      tester,
    ) async {
      reduceMotion(tester);
      final (world, id) = coverWorld(cover: null);
      await pumpPhotos(tester, world);
      await _openMenuOf(tester, id, 1);
      await tester.tap(find.text(strings.eventCoverMake));
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expectCovered(tester);
    });

    testWidgets('one that doesn\'t save stays open and says so, and Retry '
        'makes it the cover', (tester) async {
      final (world, id) = coverWorld(cover: null);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      store.fails['cover $id p1'] = [EventPhotoFailureKind.offline];
      await tester.tap(tiles.first);
      await tester.pumpAndSettle();
      await _openMenu(tester);
      await tapFor(tester, find.text(strings.eventCoverMake));
      expect(_viewer, findsOneWidget);
      expect(toastSaying(strings.eventCoverChangeFailed), findsOneWidget);

      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(store.steps, ['cover $id p1', 'cover $id p1']);
      expect(_viewer, findsNothing);
      expectCovered(tester);
    });

    testWidgets('a photo that has gone meanwhile closes, and is gone', (
      tester,
    ) async {
      final (world, id) = coverWorld(cover: null);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      storeOf(tester).fails['cover $id p1'] = [EventPhotoFailureKind.notFound];
      await tester.tap(tiles.first);
      await tester.pumpAndSettle();
      await _openMenu(tester);
      world.photos.drop('p1');
      await tester.tap(find.text(strings.eventCoverMake));
      await tester.pumpAndSettle();
      expect(_viewer, findsNothing);
      expectPlain(tester);
      expect(switchHalf('Photos · 2'), findsOneWidget);
    });

    testWidgets('a second tap while it saves does nothing', (tester) async {
      final (world, id) = coverWorld(cover: null);
      await pumpPhotos(tester, world);
      await openEventPhotos(tester, id);
      final store = storeOf(tester);
      final hold = store.holds['cover $id p1'] = Completer<void>();
      await tester.tap(tiles.first);
      await tester.pumpAndSettle();
      await _openMenu(tester);
      await tester.tap(find.text(strings.eventCoverMake));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(strings.photoOpenMore));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheetActions), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(store.steps, ['cover $id p1']);
      expectCovered(tester);
    });

    testWidgets('where the event isn\'t under it, as in the album, it goes '
        'back into its tile and a toast says so', (tester) async {
      final kit = await grid.pumpOpenPhoto(tester, me: testPeople[1]);
      await _openMenu(tester);
      await tapFor(tester, find.text(strings.eventCoverMake));
      expect(kit.store.steps, ['cover ${kit.eventId} a']);
      expect(_viewer, findsNothing);
      expect(toastSaying(strings.eventCoverMade), findsOneWidget);
    });
  });

  group('Stopping', () {
    for (final (pass, words) in [
      (withPlus, strings.eventCoverRemovedStays),
      (lapsedPlus, strings.eventCoverRemoved),
    ]) {
      testWidgets(
        '${pass.state == PhotosPassState.on ? 'with Rounds+' : 'once '
                  'it has ended'}: the cover folds away, and the photo is still '
        'there',
        (tester) async {
          final (world, id) = coverWorld(pass: pass);
          await pumpPhotos(tester, world);
          await _openMenuOf(tester, id, 2);
          await tapFor(tester, find.text(strings.eventCoverStop));
          expect(_viewer, findsNothing);
          expect(toastSaying(words), findsOneWidget);
          expect(storeOf(tester).steps, ['cover $id off']);
          await tester.pumpAndSettle();
          expectPlain(tester);
          expect(switchHalf('Photos · 3'), findsOneWidget);
        },
      );
    }
  });
}
