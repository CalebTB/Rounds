// What can be done with the open photo (V2PhotoSaved, V2PhotoSaveOff,
// V2PhotoShare, V2PhotoMenuOwn, V2PhotoMenu, V2PhotoMenuOther,
// V2PhotoRemove, V2PhotoRemoved, V2PhotoReport, V2PhotoReported; Motion 55
// · Save, menu and remove): save it to the phone, share it, and from its
// menu remove it or report it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/photo_save/photo_saver.dart';
import 'package:rounds/core/theme/photo_open_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/viewer/photo_open_button.dart';
import 'package:rounds/features/photos/viewer/photo_open_work.dart';
import 'package:rounds/features/photos/viewer/photo_pager.dart';

import '../../../support/app_harness.dart';
import '../../event/event_test_kit.dart';
import 'photo_viewer_kit.dart';

const _name = 'Photo from Bonfire night.jpg';

Finder _button(String label) => find.widgetWithText(PhotoOpenButton, label);

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('More'));
  await tester.pumpAndSettle();
}

void main() {
  group('Save', () {
    testWidgets('saves the photo itself under the event\'s name, turns to a '
        'check and says so', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      await tester.tap(_button('Save'));
      await tester.pump();
      await tester.pump();
      // The photo's own file, not its small copy.
      expect(kit.saver.saved.keys.single, _name);
      expect(
        String.fromCharCodes(kit.saver.saved[_name]!),
        kit.list.first.path,
      );
      await pumpFor(tester, AppDurations.durationBase);
      expect(_button('Saved'), findsOneWidget);
      expect(_button('Save'), findsNothing);
      expect(
        find.descendant(
          of: _button('Saved'),
          matching: find.byWidgetPredicate(
            (widget) => widget is AppIcon && widget.icon == AppIcons.check,
          ),
        ),
        findsOneWidget,
      );
      expect(toast('Saved to your phone'), findsOneWidget);
      // The toast sits over who added it, clear of the buttons.
      expect(
        tester.getRect(find.byType(AppToastView)).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('Sam')).top),
      );

      // Saved, the button has nothing left to do.
      await tester.tap(_button('Saved'), warnIfMissed: false);
      await tester.pump();
      expect(kit.saver.tries, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('the check pops in', (tester) async {
      await pumpOpenPhoto(tester);
      await tester.tap(_button('Save'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      final pop = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.byWidgetPredicate(
                (widget) => widget is AppIcon && widget.icon == AppIcons.check,
              ),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(pop.scale.value, closeTo(PhotoOpenAmounts.checkPopFrom, 0.05));
      await tester.pumpAndSettle();
      expect(pop.scale.value, 1);
    });

    testWidgets('each photo is saved for itself', (tester) async {
      await pumpOpenPhoto(tester);
      await tester.tap(_button('Save'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PhotoPager), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(_button('Save'), findsOneWidget);
      await tester.drag(find.byType(PhotoPager), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(_button('Saved'), findsOneWidget);
    });

    testWidgets('when the phone won\'t let it, a sheet says how to turn it '
        'on, and Open Settings opens them', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      kit.saver.outcome = PhotoSaveOutcome.notAllowed;
      await tester.tap(_button('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Rounds can’t save photos'), findsOneWidget);
      expect(
        find.text(
          'Adding to your photos is turned off for Rounds. Turn it on in '
          'Settings, then save again.',
        ),
        findsOneWidget,
      );
      // The sheet is dark too.
      expect(
        Theme.of(tester.element(find.text('Not now'))).brightness,
        Brightness.dark,
      );
      expect(_button('Saved'), findsNothing);
      await tester.tap(find.text('Open Settings'));
      await tester.pumpAndSettle();
      expect(kit.saver.settingsOpened, 1);
      expect(find.text('Rounds can’t save photos'), findsNothing);
      expect(viewer, findsOneWidget);
    });

    testWidgets('Not now closes the sheet and opens nothing', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      kit.saver.outcome = PhotoSaveOutcome.notAllowed;
      await tester.tap(_button('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(kit.saver.settingsOpened, 0);
      expect(find.text('Rounds can’t save photos'), findsNothing);
    });

    testWidgets('when it can\'t be saved it says so, and Retry tries again', (
      tester,
    ) async {
      final kit = await pumpOpenPhoto(tester);
      kit.saver.fails = true;
      await tester.tap(_button('Save'));
      await pumpFor(tester, AppDurations.durationBase);
      expect(toast('Couldn’t save the photo. Try again.'), findsOneWidget);
      expect(_button('Save'), findsOneWidget);
      kit.saver.fails = false;
      await tester.tap(find.text('Retry'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(kit.saver.saved.keys.single, _name);
      expect(_button('Saved'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('when the photo can\'t be fetched it says the same', (
      tester,
    ) async {
      final kit = await pumpOpenPhoto(tester);
      kit.photos.failure = EventPhotoFailureKind.offline;
      await tester.tap(_button('Save'));
      await pumpFor(tester, AppDurations.durationBase);
      expect(toast('Couldn’t save the photo. Try again.'), findsOneWidget);
      expect(kit.saver.tries, 0);
    });

    group('with the app\'s own saver, on the gal package', () {
      const gal = MethodChannel('gal');
      final asked = <MethodCall>[];
      var allowed = true;

      setUp(() {
        asked.clear();
        allowed = true;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(gal, (call) async {
              asked.add(call);
              return call.method == 'requestPermission' ? allowed : null;
            });
      });

      tearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(gal, null);
      });

      testWidgets('the phone is handed the photo\'s own file and the '
          'button says Saved', (tester) async {
        final kit = await pumpOpenPhoto(tester, realSaver: true);
        await tester.tap(_button('Save'));
        await pumpFor(tester, AppDurations.durationBase);
        final put =
            asked
                    .singleWhere((call) => call.method == 'putImageBytes')
                    .arguments
                as Map<Object?, Object?>;
        expect(put['name'], 'Photo from Bonfire night');
        expect(
          String.fromCharCodes(put['bytes']! as List<int>),
          kit.list.first.path,
        );
        expect(_button('Saved'), findsOneWidget);
        expect(toast('Saved to your phone'), findsOneWidget);
        await tester.pumpAndSettle();
      });

      testWidgets('a no to the phone\'s prompt opens the sheet that says how '
          'to turn it on, and nothing is added', (tester) async {
        allowed = false;
        await pumpOpenPhoto(tester, realSaver: true);
        await tester.tap(_button('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Rounds can’t save photos'), findsOneWidget);
        expect(asked.where((call) => call.method == 'putImageBytes'), isEmpty);
        expect(_button('Saved'), findsNothing);
      });
    });
  });

  group('Share', () {
    testWidgets('hands the photo to the phone\'s share sheet, named for the '
        'event, from the button', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      final button = tester.getRect(_button('Share'));
      await tester.tap(_button('Share'));
      await tester.pumpAndSettle();
      expect(kit.share.photos.keys.single, _name);
      expect(
        String.fromCharCodes(kit.share.photos[_name]!),
        kit.list.first.path,
      );
      expect(kit.share.origins.single, button);
      expect(find.byType(AppToastView), findsNothing);
    });

    testWidgets('when it can\'t it says so, and Retry tries again', (
      tester,
    ) async {
      final kit = await pumpOpenPhoto(tester);
      kit.photos.failure = EventPhotoFailureKind.offline;
      await tester.tap(_button('Share'));
      await pumpFor(tester, AppDurations.durationBase);
      expect(
        toast('Couldn’t share the photo. Check your connection and try again.'),
        findsOneWidget,
      );
      kit.photos.failure = null;
      await tester.tap(find.text('Retry'));
      await pumpFor(tester, AppDurations.durationBase);
      expect(kit.share.photos.keys.single, _name);
    });

    test('a name keeps out what a file\'s name can\'t hold', () {
      expect(
        photoFileName('Photo from Bonfire night'),
        'Photo from Bonfire night.jpg',
      );
      expect(
        photoFileName('Photo from Fish/chips: "the" best?'),
        'Photo from Fish chips the best.jpg',
      );
    });
  });

  group('the menu', () {
    testWidgets('on a friend\'s photo a member can report it, and not '
        'remove it', (tester) async {
      await pumpOpenPhoto(tester);
      await _openMenu(tester);
      expect(find.text('Sam’s photo'), findsOneWidget);
      expect(find.text('Sun, Oct 18 · 6 AM'), findsNWidgets(2));
      expect(find.text('Report photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
      expect(
        Theme.of(tester.element(find.text('Report photo'))).brightness,
        Brightness.dark,
      );
    });

    testWidgets('on your own photo you can remove it, and not report it', (
      tester,
    ) async {
      await pumpOpenPhoto(tester, id: 'b');
      await _openMenu(tester);
      expect(find.text('Your photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsOneWidget);
      expect(find.text('Report photo'), findsNothing);
    });

    testWidgets('the event\'s host can remove a friend\'s photo, after '
        'Report', (tester) async {
      await pumpOpenPhoto(tester, me: jordan);
      await _openMenu(tester);
      expect(find.text('Sam’s photo'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Report photo')).dy,
        lessThan(tester.getTopLeft(find.text('Remove photo')).dy),
      );
    });

    testWidgets('the group\'s owner can remove a friend\'s photo', (
      tester,
    ) async {
      await pumpOpenPhoto(tester, id: 'b', me: sam);
      await _openMenu(tester);
      expect(find.text('Taylor’s photo'), findsOneWidget);
      expect(find.text('Report photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsOneWidget);
    });
  });

  group('Remove', () {
    testWidgets('the menu becomes the question, and Cancel removes nothing', (
      tester,
    ) async {
      final kit = await pumpOpenPhoto(tester, id: 'b');
      await _openMenu(tester);
      await tester.tap(find.text('Remove photo'));
      await tester.pump();
      // The same sheet, fading from one to the other.
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(find.text('Remove this photo?'), findsOneWidget);
      expect(find.text('Your photo'), findsNothing);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'It’s removed for everyone in the group, and from the album. '
          'Copies people saved stay on their phones.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppButton, 'Remove photo'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Remove this photo?'), findsNothing);
      expect(kit.store.steps, isEmpty);
      expect(viewer, findsOneWidget);
    });

    testWidgets('confirmed, the photo shrinks and fades away and the screen '
        'under says it was removed', (tester) async {
      final kit = await pumpOpenPhoto(tester, id: 'b');
      final rest = tester.getRect(pictures);
      await _openMenu(tester);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Remove photo'));
      await tester.pump();
      await tester.pump();
      expect(kit.store.steps, ['remove b']);
      await tester.pump(AppDurations.durationBase ~/ 2);
      // Shrinking where it is, not flying to its tile.
      final going = tester.getRect(pictures);
      expect(pictures, findsOneWidget);
      expect(going.width, lessThan(rest.width));
      expect((going.center - rest.center).distance, lessThan(0.01));
      await pumpFor(tester, AppDurations.durationBase);
      expect(viewer, findsNothing);
      expect(toast('Photo removed'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('when it doesn\'t go through the photo stays, it says so, '
        'and Retry removes it', (tester) async {
      final kit = await pumpOpenPhoto(tester, id: 'b');
      kit.store.fails['remove b'] = [EventPhotoFailureKind.offline];
      await _openMenu(tester);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Remove photo'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(viewer, findsOneWidget);
      expect(
        toast(
          'Couldn’t remove the photo. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(kit.store.steps, ['remove b', 'remove b']);
      expect(viewer, findsNothing);
      expect(toast('Photo removed'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('when someone else got there first it closes and says the '
        'photo was just removed', (tester) async {
      final kit = await pumpOpenPhoto(tester, id: 'b');
      kit.store.fails['remove b'] = [EventPhotoFailureKind.notFound];
      await _openMenu(tester);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Remove photo'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(viewer, findsNothing);
      expect(toast('That photo was just removed'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('the photo going from the list while it is being removed '
        'still reads as removed', (tester) async {
      final kit = await pumpOpenPhoto(tester, id: 'b');
      final hold = kit.store.holds['remove b'] = Completer<void>();
      await _openMenu(tester);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Remove photo'));
      await pumpFor(tester, AppDurations.durationBase);
      // The live change lands before the answer.
      kit.photos.byEvent = {
        kit.eventId: [kit.list[0], kit.list[2]],
      };
      kit.photos.heard(null);
      await pumpFor(tester, AppDurations.durationBase);
      expect(viewer, findsOneWidget);
      hold.complete();
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(viewer, findsNothing);
      expect(toast('Photo removed'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('Report', () {
    testWidgets('asks first, naming who added it, and Cancel reports '
        'nothing', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      await _openMenu(tester);
      await tester.tap(find.text('Report photo'));
      await tester.pumpAndSettle();
      expect(find.text('Report this photo?'), findsOneWidget);
      expect(
        find.text(
          'It’s hidden for you right away and sent to the Rounds team to '
          'review. Sam isn’t told who reported it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(kit.store.steps, isEmpty);
      expect(viewer, findsOneWidget);
    });

    testWidgets('confirmed, it closes and the screen under says it is '
        'hidden', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      await _openMenu(tester);
      await tester.tap(find.text('Report photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Report photo'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(kit.store.steps, ['report a']);
      expect(viewer, findsNothing);
      expect(
        toast('Thanks. It’s hidden for you while we look.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('when it doesn\'t go through the photo stays and it says '
        'so', (tester) async {
      final kit = await pumpOpenPhoto(tester);
      kit.store.fails['report a'] = [EventPhotoFailureKind.offline];
      await _openMenu(tester);
      await tester.tap(find.text('Report photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, 'Report photo'));
      await pumpFor(tester, AppDurations.durationBase * 2);
      expect(viewer, findsOneWidget);
      expect(
        toast('Couldn’t send the report. Check your connection and try again.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the menu and its question hold on the smallest phone at the '
      'largest text', (tester) async {
    await pumpOpenPhoto(
      tester,
      me: jordan,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await _openMenu(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Remove photo'));
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Remove this photo?'), findsOneWidget);
  });
}
