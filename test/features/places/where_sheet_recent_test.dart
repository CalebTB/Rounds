// The Where sheet's recent places (places-1 Part A; V2Where to
// V2WhereDroidType, Motion 79): it opens on up to five places the group
// has used, most recent first; one tap uses one; the × takes one off the
// list on this phone, with Undo for five seconds; tapping the place's name
// turns the sheet into a list that narrows as you type; "Use" keeps your
// own words. With none it opens as it always did.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/place_amounts.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/places/place_matches_list.dart';
import 'package:rounds/features/places/recent_places_repository.dart';
import 'package:rounds/features/places/where_places.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../event_form/event_form_support.dart';
import 'places_support.dart';

/// Both phones show the same sheet (V2Where and V2WhereDroid).
const bothPhones = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});

/// Checks the row [finder] finds can be scrolled to, sits inside the
/// screen's sides and takes a tap.
Future<void> expectRowShows(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  final row = tester.getRect(finder);
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  expect(row.left, greaterThanOrEqualTo(0));
  expect(row.right, lessThanOrEqualTo(screen.width));
}

Future<void> openWhere(WidgetTester tester, PlacesWorld world) async {
  await world.pump(tester);
  await openCreate(tester);
  await tapShown(tester, whereField);
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testWidgets('it opens on the group\'s recent places, the most recently '
      'used first, with no keyboard (V2Where)', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);

    expect(recentHeading, findsOneWidget);
    expect(shownPlaces(tester), [for (final p in boardPlaces) p.name]);
    expect(find.text('214 Maple Street, Springfield'), findsOneWidget);
    // Riverside Park has no address: one line, as strong as the others.
    final park = tester.widget<AppMenuRow>(placeRow('Riverside Park'));
    expect(park.detail, isNull);
    expect(park.strong, isTrue);
    expect(hasKeyboard(tester, placeField), isFalse);
    expect(hasKeyboard(tester, addressField), isFalse);
    expect(find.text(strings.eventFormWhereDone), findsOneWidget);
    expect(undoButton, findsNothing);
    // The places sit between the address and Done.
    final list = tester.getRect(find.byType(AppMenuList));
    expect(list.top, greaterThan(tester.getRect(addressField).bottom));
    expect(
      list.bottom,
      lessThan(tester.getRect(find.text(strings.eventFormWhereDone)).top),
    );
  }, variant: bothPhones);

  testWidgets('it offers five at most, one of each place, and never a '
      'cancelled event\'s or another group\'s', (tester) async {
    final world = PlacesWorld();
    final other = world.crew.addGroup(name: 'Book club', members: [jordan.id]);
    world
      ..addEventAt('Oldest bar')
      ..addEventAt('The Alibi', address: '40 Dock Road')
      ..addEventAt('Second')
      ..addEventAt('Third')
      ..addEventAt('Their place', groupId: other)
      ..addEventAt('Called off', cancelled: true)
      ..addEventAt('Fourth')
      // The same place again, whatever its capitals, is still one place.
      ..addEventAt('the alibi', address: '40 dock road')
      ..addEventAt(null, address: '9 Elm Road');
    await openWhere(tester, world);

    expect(shownPlaces(tester), [
      '9 Elm Road',
      'the alibi',
      'Fourth',
      'Third',
      'Second',
    ]);
  });

  testWidgets('one tap on a place fills its name and address and goes back '
      'to the event (V2WherePicked)', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, whereField);
    await tester.tap(placeRow('Jordan’s place'));
    await tester.pumpAndSettle();

    expect(find.text(strings.eventFormWhereTitle), findsNothing);
    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'Jordan’s place');
    expect(where.detail, '214 Maple Street, Springfield');
    // The note doesn't take the keyboard: only the address's next key
    // goes on to it.
    expect(hasKeyboard(tester, noteField), isFalse);

    await tapShown(tester, mainButton);
    final sent = world.events.created.single.draft;
    expect(sent.placeName, 'Jordan’s place');
    expect(sent.address, '214 Maple Street, Springfield');
  });

  testWidgets('a place with no address clears an address typed before', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, whereField);
    await type(tester, addressField, '1 Old Road');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapShown(tester, placeRow('Riverside Park'));

    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'Riverside Park');
    expect(where.detail, isNull);
  });

  testWidgets('the × takes a place off the list and the rest close up; Undo '
      'shows for five seconds and puts it back where it was '
      '(V2WhereRemoved, Motion 79)', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    final tall = tester.getRect(find.byType(AppMenuList)).height;

    await tester.tap(removeButton('The Alibi'));
    await tester.pump();
    // It folds away rather than vanishing: still there a beat later.
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('The Alibi'), findsOneWidget);
    expect(undoButton, findsOneWidget);
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [
      'Jordan’s place',
      'Sam’s backyard',
      'The Wall',
      'Riverside Park',
    ]);
    // The sheet got shorter with it, and nothing stepped up.
    expect(tester.getRect(find.byType(AppMenuList)).height, lessThan(tall));
    expect(world.off.keys, ['the alibi\n40 dock road, springfield']);
    // The sheet is still open: no "Are you sure?".
    expect(find.text(strings.eventFormWhereTitle), findsOneWidget);

    await tester.tap(undoButton);
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [for (final p in boardPlaces) p.name]);
    expect(tester.getRect(find.byType(AppMenuList)).height, tall);
    expect(undoButton, findsNothing);
    expect(world.off, isEmpty);
  }, variant: bothPhones);

  testWidgets('Undo goes after five seconds, and the place stays off the '
      'list the next time the sheet opens, on this phone only', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(removeButton('Jordan’s place'));
    await tester.pumpAndSettle();
    await tester.pump(PlaceAmounts.undoFor - const Duration(seconds: 1));
    expect(undoButton, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(undoButton, findsNothing);
    expect(recentHeading, findsOneWidget);

    await tester.tap(find.text(strings.eventFormWhereDone));
    await tester.pumpAndSettle();
    await tapShown(tester, whereField);
    expect(shownPlaces(tester), [
      'The Alibi',
      'Sam’s backyard',
      'The Wall',
      'Riverside Park',
    ]);
    // Nothing was asked of the server but the read: the event keeps its
    // place, and everyone else their list.
    expect(world.events.updated, isEmpty);
    expect(world.events.eventIds, hasLength(5));
  });

  testWidgets('a second place removed is the one Undo brings back, and with '
      'every place removed the list folds and the heading goes with Undo', (
    tester,
  ) async {
    final world = PlacesWorld()
      ..addEventAt('The Wall')
      ..addEventAt('The Alibi');
    await openWhere(tester, world);
    await tester.tap(removeButton('The Alibi'));
    await tester.pumpAndSettle();
    await tester.tap(removeButton('The Wall'));
    await tester.pumpAndSettle();
    expect(find.byType(AppMenuRow), findsNothing);
    expect(recentHeading, findsOneWidget);

    await tester.tap(undoButton);
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), ['The Wall']);

    await tester.tap(removeButton('The Wall'));
    await tester.pumpAndSettle();
    await tester.pump(PlaceAmounts.undoFor);
    await tester.pumpAndSettle();
    expect(recentHeading, findsNothing);
    expect(find.text(strings.eventFormWhereDone), findsOneWidget);
  });

  testWidgets('a place taken off the list comes back once an event is made '
      'at it after that', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(removeButton('The Wall'));
    await tester.pumpAndSettle();
    await tester.pump(PlaceAmounts.undoFor);
    await tester.tap(find.text(strings.eventFormWhereDone));
    await tester.pumpAndSettle();

    world.events.addEvent(
      groupId: world.groupId,
      creatorId: jordan.id,
      title: 'Climbing',
      start: const StartsOn(december12),
      placeName: 'The Wall',
      address: '88 Canal Street, Springfield',
      createdAt: testToday.add(const Duration(hours: 1)),
    );
    await tapShown(tester, whereField);
    expect(shownPlaces(tester).first, 'The Wall');
  });

  testWidgets('tapping the place\'s name turns the sheet into a list: the '
      'address and Done fold away and the places stay (V2WhereType)', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();

    expect(hasKeyboard(tester, placeField), isTrue);
    expect(anyAddressField, findsNothing);
    expect(find.text(strings.eventFormWhereDone), findsNothing);
    expect(recentHeading, findsOneWidget);
    expect(find.byType(AppMenuRow), findsNWidgets(5));
    expect(removeButton('Jordan’s place'), findsOneWidget);
    expect(
      tester.getRect(find.byType(AppMenuList)).top,
      greaterThan(tester.getRect(placeField).bottom),
    );
  }, variant: bothPhones);

  testWidgets('typing narrows the places to the ones it matches, under Use '
      'with your words, and the sheet doesn\'t move (V2WhereMatch)', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    final sheet = tester.getRect(find.byType(WherePlaces));

    await tester.enterText(editableIn(placeField), 'river');
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [
      strings.placesUseOwn('river'),
      'Riverside Park',
    ]);
    expect(strings.placesUseOwn('river'), 'Use “river”');
    expect(tester.widget<AppMenuRow>(useRow('river')).icon, AppIcons.edit);
    expect(recentHeading.hitTestable(), findsNothing);
    expect(removeButton('Riverside Park').hitTestable(), findsNothing);
    expect(tester.getRect(find.byType(WherePlaces)), sheet);

    // A word of the address finds a place too, and so does a later word
    // of the name, whatever the capitals.
    await tester.enterText(editableIn(placeField), 'MAPLE');
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [
      strings.placesUseOwn('MAPLE'),
      'Jordan’s place',
    ]);
    await tester.enterText(editableIn(placeField), 'park');
    await tester.pumpAndSettle();
    expect(shownPlaces(tester).last, 'Riverside Park');
    // Nothing matches: only your own words.
    await tester.enterText(editableIn(placeField), 'Dave’s garage');
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [strings.placesUseOwn('Dave’s garage')]);
    expect(tester.getRect(find.byType(WherePlaces)), sheet);

    // Cleared, the recent places are back.
    await tester.enterText(editableIn(placeField), '');
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [for (final p in boardPlaces) p.name]);
  }, variant: bothPhones);

  testWidgets('a match fills its name and address and goes back to the '
      'event', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    await tester.enterText(editableIn(placeField), 'ali');
    await tester.pumpAndSettle();
    await tester.tap(shownRow('The Alibi'));
    await tester.pumpAndSettle();

    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'The Alibi');
    expect(where.detail, '40 Dock Road, Springfield');
  });

  testWidgets('Use keeps your own words and goes on to the address: the '
      'places fold away and Done is back (V2WhereOwn)', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    await tester.enterText(editableIn(placeField), 'Dave’s garage');
    await tester.pumpAndSettle();
    await tester.tap(useRow('Dave’s garage'));
    await tester.pumpAndSettle();

    expect(textIn(tester, placeField), 'Dave’s garage');
    expect(hasKeyboard(tester, addressField), isTrue);
    expect(hasKeyboard(tester, placeField), isFalse);
    expect(find.byType(AppMenuRow), findsNothing);
    expect(recentHeading, findsNothing);
    expect(find.text(strings.eventFormWhereDone), findsOneWidget);

    // Back on the name, the list is back, on what is typed.
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [strings.placesUseOwn('Dave’s garage')]);
    expect(anyAddressField, findsNothing);
  }, variant: bothPhones);

  testWidgets('the name\'s next key goes on to the address as Use does, and '
      'the address\'s closes the sheet onto the note', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    await tester.enterText(editableIn(placeField), 'Dave’s garage');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(hasKeyboard(tester, addressField), isTrue);
    expect(find.byType(AppMenuRow), findsNothing);

    await tester.enterText(editableIn(addressField), '5 Mill Lane');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormWhereTitle), findsNothing);
    expect(hasKeyboard(tester, noteField), isTrue);
    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'Dave’s garage');
    expect(where.detail, '5 Mill Lane');
  });

  testWidgets('with the keyboard put away the sheet is at rest again: the '
      'fields, the places and Done', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(addressField, findsOneWidget);
    expect(find.text(strings.eventFormWhereDone), findsOneWidget);
    expect(find.byType(AppMenuRow), findsNWidgets(5));
  });

  testWidgets('with no recent places it opens as it always did: the '
      'keyboard on the place\'s name, the address and Done (V2WhereFirst)', (
    tester,
  ) async {
    final world = PlacesWorld();
    await openWhere(tester, world);
    expect(world.places.asked.single.groupId, world.groupId);
    expect(hasKeyboard(tester, placeField), isTrue);
    expect(recentHeading, findsNothing);
    expect(addressField, findsOneWidget);
    expect(find.text(strings.eventFormWhereDone), findsOneWidget);

    // Typing offers nothing: no Use row without places to choose from.
    await tester.enterText(editableIn(placeField), 'river');
    await tester.pumpAndSettle();
    expect(find.byType(AppMenuRow), findsNothing);
    expect(addressField, findsOneWidget);
  }, variant: bothPhones);

  testWidgets('just a guest list has no group, so no recent places are '
      'read or shown', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, find.byType(WhosItForField));
    await tapShown(tester, find.text(strings.whosItForGuestList));
    await tapShown(tester, whereField);
    expect(world.places.asked, isEmpty);
    expect(recentHeading, findsNothing);
    expect(hasKeyboard(tester, placeField), isTrue);
  });

  testWidgets('Edit event offers its group\'s recent places too', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    final id = world.addSamsEvent(placeName: 'Old hall');
    await world.pump(tester);
    await openEdit(tester, id);
    await tapShown(tester, whereField);
    expect(world.places.asked.single.groupId, world.groupId);
    expect(textIn(tester, placeField), 'Old hall');
    expect(shownPlaces(tester), contains('Jordan’s place'));
    await tester.tap(placeRow('Jordan’s place'));
    await tester.pumpAndSettle();
    expect(tester.widget<AppSummaryField>(whereField).title, 'Jordan’s place');
  });

  testWidgets('with no connection the places kept on the phone still show, '
      'and your own words still work', (tester) async {
    final world = PlacesWorld()..places.failure = const PlacesFailure();
    world.memory.kept[(sam.id, world.groupId)] = [
      place('The Alibi', address: '40 Dock Road, Springfield'),
      place('The Wall'),
    ];
    await openWhere(tester, world);
    expect(shownPlaces(tester), ['The Alibi', 'The Wall']);
    await tester.tap(placeField);
    await tester.pumpAndSettle();
    await tester.enterText(editableIn(placeField), 'Dave’s garage');
    await tester.pumpAndSettle();
    await tester.tap(useRow('Dave’s garage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventFormWhereDone));
    await tester.pumpAndSettle();
    expect(tester.widget<AppSummaryField>(whereField).title, 'Dave’s garage');
  });

  testWidgets('with no connection and nothing kept it opens on the '
      'keyboard, as with no places', (tester) async {
    final world = PlacesWorld()
      ..addBoardPlaces()
      ..places.failure = const PlacesFailure();
    await openWhere(tester, world);
    expect(recentHeading, findsNothing);
    expect(hasKeyboard(tester, placeField), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the places kept on the phone show at once, and what the '
      'server has now takes their place while nothing is touched', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    world.memory.kept[(sam.id, world.groupId)] = [place('The Wall')];
    world.places.hold = Completer<void>();
    await world.pump(tester);
    await openCreate(tester);
    await tester.ensureVisible(whereField);
    await tester.tap(whereField);
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), ['The Wall']);
    expect(hasKeyboard(tester, placeField), isFalse);

    world.places.hold!.complete();
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), [for (final p in boardPlaces) p.name]);
    // And they are kept for the next time.
    expect(world.memory.kept[(sam.id, world.groupId)], hasLength(5));
  });

  testWidgets('once a field is tapped the list holds: a late read doesn\'t '
      'change it under your finger', (tester) async {
    final world = PlacesWorld()..addBoardPlaces();
    world.memory.kept[(sam.id, world.groupId)] = [place('The Wall')];
    world.places.hold = Completer<void>();
    await world.pump(tester);
    await openCreate(tester);
    await tester.ensureVisible(whereField);
    await tester.tap(whereField);
    await tester.pumpAndSettle();
    await tester.tap(placeField);
    await tester.pumpAndSettle();

    world.places.hold!.complete();
    await tester.pumpAndSettle();
    expect(shownPlaces(tester), ['The Wall']);
  });

  testWidgets('a slow first read: the keyboard waits a second for the '
      'places, then rises on the name, and the list stays as it is', (
    tester,
  ) async {
    final world = PlacesWorld()..addBoardPlaces();
    world.places.hold = Completer<void>();
    await world.pump(tester);
    await openCreate(tester);
    await tester.ensureVisible(whereField);
    await tester.tap(whereField);
    await tester.pumpAndSettle();
    expect(hasKeyboard(tester, placeField), isFalse);
    expect(addressField, findsOneWidget);

    await tester.pump(PlaceAmounts.keyboardWaits);
    await tester.pumpAndSettle();
    expect(hasKeyboard(tester, placeField), isTrue);

    world.places.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppMenuRow), findsNothing);
    expect(addressField, findsOneWidget);
    // They are there the next time.
    await tester.tap(find.text(strings.eventFormWhereDone));
    await tester.pumpAndSettle();
    await tapShown(tester, whereField);
    expect(find.byType(AppMenuRow), findsNWidgets(5));
  });

  testWidgets('the × says which place it removes, and each place is a '
      'button', (tester) async {
    final handle = tester.ensureSemantics();
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    expect(
      tester.getSemantics(removeButton('Riverside Park')),
      isSemantics(
        isButton: true,
        label: 'Remove Riverside Park from recent places',
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Jordan’s place\n214 Maple Street')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('with Reduce Motion on a removed place is gone without '
      'folding, and Undo still works', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = PlacesWorld()..addBoardPlaces();
    await openWhere(tester, world);
    final tall = tester.getRect(find.byType(AppMenuList)).height;
    await tester.tap(removeButton('The Alibi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Nothing folds: its room is all there or all gone, never part.
    final row = tester.getRect(placeRow('The Wall')).height;
    expect(
      tester.getRect(find.byType(AppMenuList)).height,
      anyOf(tall, tall - row),
    );
    await tester.pumpAndSettle();
    await tester.tap(undoButton);
    await tester.pumpAndSettle();
    expect(find.byType(AppMenuRow), findsNWidgets(5));
    expect(tester.getRect(find.byType(AppMenuList)).height, tall);
  });

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('the sheet with five places and the longest names holds on '
          'the ${phone.name} at ${scale}x text', (tester) async {
        final world = PlacesWorld()
          ..addBoardPlaces()
          ..addEventAt(
            'The yellow house at the end of the lane by the old mill pond',
            address:
                '12345 North Old Springfield Station Road, Apartment 1234, '
                'Springfield, Illinois 62701',
          );
        await world.pump(tester, phone: phone, textScale: scale);
        await openCreate(tester);
        await tapShown(tester, whereField);
        expect(tester.takeException(), isNull);
        for (final part in [
          find.text(strings.eventFormWhereTitle),
          placeField,
          addressField,
          recentHeading,
          removeButton('The Wall'),
          find.text(strings.eventFormWhereDone),
        ]) {
          await expectReachable(tester, part);
        }
        // A place's name and address are one line each, ending in "…"
        // when they run long, as the boards draw them: the row is whole
        // and can be tapped.
        // The long one is the newest, so the oldest board place is out.
        for (final title in [
          'The yellow house at the end of the lane by the old mill pond',
          for (final p in boardPlaces.take(4)) p.name,
        ]) {
          await expectRowShows(tester, placeRow(title));
        }

        await tester.ensureVisible(removeButton('Jordan’s place'));
        await tester.pumpAndSettle();
        await tester.tap(removeButton('Jordan’s place'));
        await tester.pumpAndSettle();
        await expectReachable(tester, undoButton);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(placeField);
        await tester.pumpAndSettle();
        await tester.tap(placeField);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.enterText(editableIn(placeField), 'the');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectRowShows(tester, useRow('the'));
        await expectRowShows(
          tester,
          find.descendant(
            of: find.byType(PlaceMatchesList),
            matching: placeRow('The Alibi'),
          ),
        );
      });
    }
  }
}
