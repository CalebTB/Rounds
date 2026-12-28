// The form's Event cover row (V2CreateCover, V2CreateCovered,
// V2EditCovered; Motion 62 · Choosing a cover).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/photos/photo_picker.dart';
import 'package:rounds/core/theme/event_cover_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/event_cover_row.dart';
import 'package:rounds/features/photos/cover/event_cover_picture.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../../support/app_harness.dart';
import '../photos/cover/cover_test_kit.dart';
import 'event_form_support.dart' show nameField, pickDayOnAndroid, type;

final _row = find.byType(EventCoverRow);
Finder _inRow(String words) =>
    find.descendant(of: _row, matching: find.text(words));

Future<void> _open(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).push(path);
  await tester.pumpAndSettle();
}

Future<void> _tapInRow(WidgetTester tester, String words) async {
  await tester.ensureVisible(_row);
  await tester.pumpAndSettle();
  await tester.tap(_inRow(words));
}

/// How far the picture has popped: its scale, and how much of it shows.
(double, double) _pop(WidgetTester tester) {
  final picture = find.descendant(of: _row, matching: find.byType(ClipRRect));
  Finder over(Type type) =>
      find.ancestor(of: picture.first, matching: find.byType(type)).first;
  return (
    tester.widget<Transform>(over(Transform)).transform.getMaxScaleOnAxis(),
    tester.widget<Opacity>(over(Opacity)).opacity,
  );
}

void main() {
  group('A new event', () {
    Future<FakeEventPhotoStore> create(
      WidgetTester tester, {
      PhotosPass pass = neverPlus,
      FakePhotoPicker? picker,
    }) async {
      final world = EventWorld(sam);
      world.photos.passes = {world.groupId: pass};
      await pumpPhotos(
        tester,
        world,
        picker: picker ?? FakePhotoPicker(photo: testPhotoBytes),
        ids: ['e1', 'k1', 'n1'],
      );
      final store = storeOf(tester);
      await _open(tester, AppRoutes.newEvent);
      return store;
    }

    testWidgets('says what a cover is for, with Add, in a free group too '
        '(V2CreateCover)', (tester) async {
      await create(tester);
      await tester.ensureVisible(_row);
      expect(_inRow(strings.eventCoverTitle), findsOneWidget);
      expect(_inRow(strings.eventCoverRowNote), findsOneWidget);
      expect(_inRow(strings.eventCoverAdd), findsOneWidget);
      expect(find.textContaining('Rounds+'), findsNothing);
    });

    testWidgets('Motion 62: the picked picture pops into the row and Add '
        'becomes Change', (tester) async {
      final picker = FakePhotoPicker(photo: testPhotoBytes);
      await create(tester, picker: picker);
      final words = tester.getTopLeft(_inRow(strings.eventCoverTitle)).dx;
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pump();
      await tester.pump();
      expect(picker.asked, [PhotoSource.library]);
      await tester.pump(AppDurations.durationFast * 0.3);
      final (scale, shows) = _pop(tester);
      expect(scale, greaterThan(EventCoverAmounts.popFrom));
      expect(shows, greaterThan(0));
      await tester.pumpAndSettle();
      expect(_pop(tester), (1, 1));
      expect(_inRow(strings.eventCoverChange), findsOneWidget);
      expect(_inRow(strings.eventCoverAdd), findsNothing);
      expect(
        tester.getTopLeft(_inRow(strings.eventCoverTitle)).dx - words,
        EventCoverAmounts.rowWidth + AppSpacing.space3,
      );
    });

    testWidgets('with Reduce Motion on the room is there at once and the '
        'picture only fades', (tester) async {
      reduceMotion(tester);
      await create(tester);
      final words = tester.getTopLeft(_inRow(strings.eventCoverTitle)).dx;
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pump();
      await tester.pump();
      await tester.pump(MotionPlan.fade.duration * 0.4);
      expect(_pop(tester).$1, 1);
      expect(
        tester.getTopLeft(_inRow(strings.eventCoverTitle)).dx - words,
        EventCoverAmounts.rowWidth + AppSpacing.space3,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('backing out of the phone\'s photos changes nothing', (
      tester,
    ) async {
      await create(tester, picker: FakePhotoPicker());
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pumpAndSettle();
      expect(_inRow(strings.eventCoverAdd), findsOneWidget);
      // Nothing to lose, so Cancel just closes.
      await tester.tap(find.text(strings.topBarCancel));
      await tester.pumpAndSettle();
      expect(_row, findsNothing);
    });

    testWidgets('a picked cover is something to lose: Cancel asks first', (
      tester,
    ) async {
      final store = await create(tester);
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.topBarCancel));
      await tester.pumpAndSettle();
      expect(_row, findsOneWidget);
      expect(store.steps, isEmpty);
    });

    testWidgets('it goes up once the event is made, as its cover', (
      tester,
    ) async {
      final store = await create(tester);
      await type(tester, nameField, 'Lake day');
      await pickDayOnAndroid(tester, 30);
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pumpAndSettle();
      expect(store.steps, isEmpty);
      final send = find.text(strings.eventFormSendTo('The Usuals'));
      await tester.ensureVisible(send);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(store.steps.first, 'start n1 as cover');
      expect(store.steps.last, 'finish n1');
    });
  });

  group('Editing an event', () {
    Future<FakeEventPhotoStore> edit(
      WidgetTester tester,
      (EventWorld, String) world,
    ) async {
      await pumpPhotos(
        tester,
        world.$1,
        picker: FakePhotoPicker(photo: testPhotoBytes),
        ids: ['k1', 'n1'],
      );
      final store = storeOf(tester);
      await _open(tester, AppRoutes.editEvent(world.$2));
      return store;
    }

    testWidgets('shows the cover it has, and Change opens its menu '
        '(V2EditCovered)', (tester) async {
      await edit(tester, coverWorld(upcoming: true));
      await tester.ensureVisible(_row);
      expect(
        find.descendant(of: _row, matching: find.byType(EventCoverPicture)),
        findsOneWidget,
      );
      expect(_pop(tester), (1, 1));
      await _tapInRow(tester, strings.eventCoverChange);
      await tester.pumpAndSettle();
      expect(find.text(strings.eventCoverChooseEvent), findsOneWidget);
      await tapFor(tester, find.text(strings.eventCoverRemove));
      expect(toastSaying(strings.eventCoverRemovedStays), findsOneWidget);
      expect(_inRow(strings.eventCoverAdd), findsOneWidget);
      expect(_pop(tester).$2, 0);
      await tester.pumpAndSettle();
    });

    testWidgets('a remove that fails says so over the form', (tester) async {
      final world = coverWorld(upcoming: true);
      await pumpPhotos(tester, world.$1);
      storeOf(tester).fails['cover ${world.$2} off'] = [
        EventPhotoFailureKind.offline,
      ];
      await _open(tester, AppRoutes.editEvent(world.$2));
      await _tapInRow(tester, strings.eventCoverChange);
      await tester.pumpAndSettle();
      await tapFor(tester, find.text(strings.eventCoverRemove));
      expect(toastSaying(strings.eventCoverChangeFailed), findsOneWidget);
      expect(_inRow(strings.eventCoverChange), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('with none, Add goes straight to the phone, and it shows at '
        'once', (tester) async {
      final store = await edit(tester, freeCoverWorld(covered: false));
      await _tapInRow(tester, strings.eventCoverAdd);
      await tester.pumpAndSettle();
      expect(store.steps.first, 'start n1 as cover');
      expect(_inRow(strings.eventCoverChange), findsOneWidget);
    });
  });
}
