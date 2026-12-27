// A free group's Photos page and the line after Rounds+ ends (photos-1
// Part E; V2PhotosLocked, V2PhotosLapsed, V2AlbumLapsed).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/photos/locked/photos_lapsed_line.dart';
import 'package:rounds/features/photos/locked/photos_locked_examples.dart';
import 'package:rounds/features/photos/locked/photos_locked_page.dart';
import 'package:rounds/features/photos/locked/rounds_plus_chip.dart';
import 'package:rounds/features/photos/shared/photo_tile.dart';

import '../../../support/app_harness.dart';
import '../../../support/real_font.dart';
import '../../../support/router_path.dart';
import '../../event/event_test_kit.dart';

const _body =
    'With Rounds+, everyone adds photos to every event, and the group keeps '
    'them all in one album.';

/// Pushes [child] over Home, inside the Home tab as an event's page is, in
/// the whole app, inside a page's margins and scroll view, as the event's
/// Photos page and the album place it.
Future<EventWorld> _open(
  WidgetTester tester,
  Widget Function(EventWorld world) child, {
  EventWorld? world,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  world ??= EventWorld(taylor);
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    phone: phone,
    textScale: textScale,
  );
  final page = child(world);
  unawaited(
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.space4),
              child: page,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return world;
}

void main() {
  setUpAll(loadRoboto);

  group('a free group’s Photos page', () {
    testWidgets('is one card: three example pictures under a padlock, what '
        'the pass does for everyone in the group with the chip at the end '
        'of its first line, and See Rounds+', (tester) async {
      await _open(tester, (world) => PhotosLockedPage(groupId: world.groupId));

      final card = tester.getRect(find.byType(AppCard));
      expect(card.left, AppSpacing.space4);
      expect(card.right, everydayPhone.size.width - AppSpacing.space4);

      final chip = find.byType(RoundsPlusChip);
      expect(
        find.descendant(of: chip, matching: find.text('Rounds+')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppIcon>(
              find.descendant(of: chip, matching: find.byType(AppIcon)),
            )
            .icon,
        AppIcons.lock,
      );
      // On the heading's line, at its far end (Caleb, Dec 25, 2026: a
      // pill never sits on a row above its title).
      final heading = tester.getRect(find.text('Keep this night’s photos'));
      expect(tester.getRect(chip).right, card.right - AppSpacing.space4);
      expect(tester.getRect(chip).center.dy, closeTo(heading.center.dy, 0.5));
      expect(
        tester.getRect(chip).left,
        greaterThanOrEqualTo(heading.right + AppSpacing.space3),
      );

      // Three across, the board's pictures in its order, a little faded.
      final tiles = find.byType(PhotoTile);
      expect(tiles, findsNWidgets(3));
      expect(tester.getRect(tiles.at(0)).top, tester.getRect(tiles.at(2)).top);
      final pictures = tester.widgetList<Image>(
        find.descendant(of: tiles, matching: find.byType(Image)),
      );
      expect([
        for (final picture in pictures) (picture.image as AssetImage).keyName,
      ], PhotosLockedExamples.pictures);
      for (final picture in pictures) {
        expect(picture.opacity!.value, PhotoAmounts.lockedPhotoShown);
        expect(picture.fit, BoxFit.cover);
      }

      // The padlock sits over the middle of the three.
      final examples = find.byType(PhotosLockedExamples);
      final padlock = find.descendant(
        of: examples,
        matching: find.byType(AppIcon),
      );
      expect(tester.widget<AppIcon>(padlock).icon, AppIcons.lock);
      final middle = tester.getCenter(examples);
      expect(tester.getCenter(padlock).dx, moreOrLessEquals(middle.dx));
      expect(tester.getCenter(padlock).dy, moreOrLessEquals(middle.dy));

      // Each in the board's style and colour.
      final colors = tester.element(chip).colors;
      Text words(String text) => tester.widget<Text>(find.text(text));
      BoxDecoration ground(Finder of) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(of: of, matching: find.byType(DecoratedBox))
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(ground(chip).color, colors.sunnyTint);
      expect(
        words('Rounds+').style,
        AppTextStyles.captionStrong.copyWith(color: colors.sunnyInk),
      );
      final circle = ground(
        find.descendant(of: examples, matching: find.byType(Stack)).first,
      );
      expect(circle.color, colors.surface);
      expect(circle.shape, BoxShape.circle);
      expect(circle.boxShadow, tester.element(chip).shadows.shadowFloat);
      expect(
        words('Keep this night’s photos').style,
        AppTextStyles.bodyStrong.copyWith(color: colors.text),
      );
      expect(
        words('$_body One pass covers all 7 of you.').style,
        AppTextStyles.footnote.copyWith(color: colors.textMuted),
      );
      expect(
        tester.widget<AppCard>(find.byType(AppCard)).kind,
        AppCardKind.section,
      );
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'See Rounds+'))
            .size,
        AppButtonSize.medium,
      );

      // The test people are seven.
      expect(find.text('$_body One pass covers all 7 of you.'), findsOneWidget);

      final button = find.widgetWithText(AppButton, 'See Rounds+');
      expect(tester.getRect(button).left, card.left + AppSpacing.space4);
      expect(tester.getRect(button).right, card.right - AppSpacing.space4);
      expect(
        tester.getRect(button).bottom,
        moreOrLessEquals(card.bottom - AppSpacing.space4, epsilon: 1),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('its example pictures come with the app', (tester) async {
      for (final picture in PhotosLockedExamples.pictures) {
        final bytes = await tester.runAsync(() => rootBundle.load(picture));
        // A JPEG, by its first two bytes.
        expect(bytes!.getUint16(0), 0xFFD8, reason: picture);
      }
    });

    test('counts the group only when there is someone to share with', () {
      expect(strings.photosLockedBody(0), _body);
      expect(strings.photosLockedBody(1), _body);
      expect(
        strings.photosLockedBody(2),
        '$_body One pass covers both of you.',
      );
      expect(
        strings.photosLockedBody(8),
        '$_body One pass covers all 8 of you.',
      );
    });

    testWidgets('says “both of you” in a group of two, and leaves the count '
        'out for a group that isn’t the person’s', (tester) async {
      final world = EventWorld(taylor, members: [taylor, testPeople[1]]);
      await _open(
        tester,
        world: world,
        (world) => Column(
          spacing: AppSpacing.space4,
          children: [
            PhotosLockedPage(groupId: world.groupId),
            const PhotosLockedPage(groupId: 'someone-elses'),
          ],
        ),
      );
      expect(find.text('$_body One pass covers both of you.'), findsOneWidget);
      expect(find.text(_body), findsOneWidget);
    });

    testWidgets('a screen reader hears the pictures as one, “Example '
        'photos”, and the heading as a heading', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, (world) => PhotosLockedPage(groupId: world.groupId));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Example photos')),
        isSemantics(label: 'Example photos', isImage: true),
      );
      expect(
        tester.getSemantics(find.text('Keep this night’s photos')),
        isSemantics(label: 'Keep this night’s photos', isHeader: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('See Rounds+')),
        isSemantics(label: 'See Rounds+', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('See Rounds+ opens the group’s Group settings, until the Buy '
        'screen is there', (tester) async {
      await _open(tester, (world) => PhotosLockedPage(groupId: world.groupId));
      await tester.tap(find.text('See Rounds+'));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crewManage);
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('for a group that isn’t the selected one, it opens that '
        'group’s settings over the page, without switching to it', (
      tester,
    ) async {
      final world = EventWorld(taylor);
      final other = world.crew.addGroup(
        name: 'Book club',
        members: [taylor.id, testPeople[1].id],
      );
      await _open(
        tester,
        world: world,
        (_) => PhotosLockedPage(groupId: other),
      );
      await tester.tap(find.text('See Rounds+'));
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.youGroupManageOn(AppRoutes.home, other),
      );
      expect(
        tester.widget<ManageScreen>(find.byType(ManageScreen).last).groupId,
        other,
      );
    });

    for (final phone in [smallestPhone, largestPhone]) {
      for (final textScale in phoneTextScales) {
        testWidgets('holds on the ${phone.name} at $textScale times the text '
            'size', (tester) async {
          await _open(
            tester,
            (world) => PhotosLockedPage(groupId: world.groupId),
            phone: phone,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          final card = tester.getRect(find.byType(AppCard));
          for (final part in [
            find.byType(RoundsPlusChip),
            find.byType(PhotosLockedExamples),
            find.text('Keep this night’s photos'),
            find.widgetWithText(AppButton, 'See Rounds+'),
          ]) {
            final at = tester.getRect(part);
            expect(at.left, greaterThanOrEqualTo(card.left), reason: '$part');
            expect(at.right, lessThanOrEqualTo(card.right), reason: '$part');
          }
          // Still square, three across.
          final tile = tester.getRect(find.byType(PhotoTile).first);
          expect(tile.width, moreOrLessEquals(tile.height));
          await tester.ensureVisible(find.text('See Rounds+'));
          await tester.pumpAndSettle();
          expect(find.text('See Rounds+').hitTestable(), findsOneWidget);
        });
      }
    }
  });

  testWidgets('both take the dark theme’s colours in dark', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _open(
      tester,
      (world) => Column(
        spacing: AppSpacing.space4,
        children: [
          PhotosLockedPage(groupId: world.groupId),
          PhotosLapsedLine(groupId: world.groupId, endedAt: null),
        ],
      ),
    );
    final dark = AppColors.dark;
    expect(tester.element(find.byType(PhotosLockedPage)).colors, dark);
    expect(
      tester.widget<Text>(find.text('Keep this night’s photos')).style!.color,
      dark.text,
    );
    expect(
      tester.widget<Text>(find.text('Rounds+ ended')).style!.color,
      dark.sunnyInk,
    );
    expect(tester.takeException(), isNull);
  });

  group('the line after Rounds+ ends', () {
    // 3 AM on Mar 4 in UTC is still the evening of Mar 3 in Central. The
    // tests' today is Nov 28, 2026.
    final ended = DateTime.utc(2026, 3, 4, 3);

    testWidgets('says the day it ended as the phone’s calendar read it, '
        'that the photos stay, and offers Renew', (tester) async {
      await _open(
        tester,
        (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
      );
      final line = tester.getRect(find.byType(PhotosLapsedLine));
      expect(line.left, AppSpacing.space4);
      expect(line.right, everydayPhone.size.width - AppSpacing.space4);

      final title = find.text('Rounds+ ended on Mar 3');
      final kept = find.text('You can still see and save every photo.');
      expect(tester.getRect(title).left, line.left + AppSpacing.space3);
      expect(tester.getRect(kept).top, tester.getRect(title).bottom);

      // Renew sits beside the words, at the end.
      final renew = find.widgetWithText(AppButton, 'Renew');
      expect(tester.widget<AppButton>(renew).tone, AppButtonTone.surface);
      expect(tester.widget<AppButton>(renew).size, AppButtonSize.small);
      expect(
        tester.getRect(renew).right,
        moreOrLessEquals(line.right - AppSpacing.space3),
      );
      expect(
        tester.getRect(renew).left,
        greaterThan(tester.getRect(kept).right),
      );
      expect(
        tester.getCenter(renew).dy,
        moreOrLessEquals(line.center.dy, epsilon: 1),
      );

      // On `sunny-tint`, in `sunny-ink`.
      final colors = tester.element(title).colors;
      final ground = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PhotosLapsedLine),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final box = ground.decoration as BoxDecoration;
      expect(box.color, colors.sunnyTint);
      expect(box.borderRadius, BorderRadius.circular(AppRadii.radiusSm));
      expect(
        tester.widget<Text>(title).style,
        AppTextStyles.calloutStrong.copyWith(color: colors.sunnyInk),
      );
      expect(
        tester.widget<Text>(kept).style,
        AppTextStyles.footnote.copyWith(color: colors.sunnyInk),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('adds the year once it ended in another year', (tester) async {
      await _open(
        tester,
        (world) => PhotosLapsedLine(
          groupId: world.groupId,
          endedAt: DateTime.utc(2025, 3, 4, 3),
        ),
      );
      expect(find.text('Rounds+ ended on Mar 3, 2025'), findsOneWidget);
    });

    testWidgets('a screen reader hears both lines, then Renew as a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
      );
      expect(find.bySemanticsLabel('Rounds+ ended on Mar 3'), findsOneWidget);
      expect(
        find.bySemanticsLabel('You can still see and save every photo.'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Renew')),
        isSemantics(label: 'Renew', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('after Renew the event is still open under its own tab', (
      tester,
    ) async {
      final world = EventWorld(taylor);
      final eventId = world.friendsgiving(title: 'Bonfire night');
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        clock: world.clock,
        timeZone: zone,
      );
      await openEvent(tester, eventId);
      // Over the event, in the Events tab, as its Photos page is.
      unawaited(
        Navigator.of(tester.element(find.byType(EventScreen))).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: SafeArea(
                child: PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renew'));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crewManage);
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AppTabBar),
          matching: find.text(strings.tabEvents),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Renew').hitTestable(), findsOneWidget);
      expect(find.byType(EventScreen, skipOffstage: false), findsOneWidget);
    });

    testWidgets('reads “Rounds+ ended” when the day isn’t known', (
      tester,
    ) async {
      await _open(
        tester,
        (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: null),
      );
      expect(find.text('Rounds+ ended'), findsOneWidget);
      expect(
        find.text('You can still see and save every photo.'),
        findsOneWidget,
      );
    });

    testWidgets('Renew opens the group’s Group settings, until the Buy '
        'screen is there', (tester) async {
      await _open(
        tester,
        (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
      );
      await tester.tap(find.text('Renew'));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.crewManage);
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    });

    for (final phone in [smallestPhone, largestPhone]) {
      for (final textScale in phoneTextScales) {
        testWidgets('holds on the ${phone.name} at $textScale times the text '
            'size', (tester) async {
          await _open(
            tester,
            (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
            phone: phone,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          final line = tester.getRect(find.byType(PhotosLapsedLine));
          final renew = tester.getRect(find.widgetWithText(AppButton, 'Renew'));
          for (final words in [
            'Rounds+ ended on Mar 3',
            'You can still see and save every photo.',
          ]) {
            final at = tester.getRect(find.text(words));
            expect(at.left, greaterThanOrEqualTo(line.left), reason: words);
            expect(at.right, lessThanOrEqualTo(line.right), reason: words);
            // Never under or over the button.
            expect(at.overlaps(renew), isFalse, reason: words);
          }
          expect(renew.left, greaterThanOrEqualTo(line.left));
          expect(renew.right, lessThanOrEqualTo(line.right));
          expect(renew.height, greaterThanOrEqualTo(AppSizes.tapMin));
        });
      }
    }

    testWidgets('Renew goes under the words once they wouldn’t fit beside '
        'it', (tester) async {
      await _open(
        tester,
        (world) => PhotosLapsedLine(groupId: world.groupId, endedAt: ended),
        phone: smallestPhone,
        textScale: largestTextScale,
      );
      expect(
        tester.getRect(find.widgetWithText(AppButton, 'Renew')).top,
        greaterThanOrEqualTo(
          tester
              .getRect(find.text('You can still see and save every photo.'))
              .bottom,
        ),
      );
    });
  });
}
