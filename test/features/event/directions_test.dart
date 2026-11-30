// The address and Directions open the maps chooser (screen build notes,
// set 3; decision 7; Sprint 5's "Done when": "The address opens the maps
// chooser on an iPhone and on an Android phone"). On iPhone, its own
// action sheet of the maps apps found, plus Copy address; on Android, the
// phone's own chooser. No address, nothing to tap.
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActionSheet;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/maps/maps_app.dart';
import 'package:rounds/core/theme/theme.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

const address = '214 Maple Street, Springfield';

/// What reached the phone's clipboard.
List<String> watchClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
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
  return copied;
}

/// A confirm toast passes by on its own: catch it while it shows.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

Finder get sheet => find.byType(CupertinoActionSheet);

/// The choices in iPhone's sheet, top to bottom, Cancel last.
List<String> sheetChoices(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: sheet, matching: find.byType(Text)),
  ))
    text.data!,
];

Future<void> tapAddress(WidgetTester tester) async {
  await tester.tap(onEvent(find.text(address)));
  await tester.pumpAndSettle();
}

Future<void> tapDirections(WidgetTester tester) async {
  await tester.tap(onEvent(find.text(strings.eventDirections)));
  await tester.pumpAndSettle();
}

void main() {
  group('on iPhone', () {
    testWidgets('with only Apple Maps: the sheet offers it and Copy '
        'address, then Cancel', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tapAddress(tester);

      expect(sheet, findsOneWidget);
      expect(sheetChoices(tester), [
        address,
        strings.eventMapsAppleMaps,
        strings.eventMapsCopyAddress,
        strings.eventMapsCancel,
      ]);
      await tester.tap(find.text(strings.eventMapsCancel));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(world.maps.opened, isEmpty);
    });

    testWidgets('with Google Maps and Waze installed too, all three in '
        'order; the address shows the place, Directions asks for '
        'directions', (tester) async {
      final world = EventWorld(alex);
      world.maps.installed = MapsApp.values;
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      await tapAddress(tester);
      expect(sheetChoices(tester), [
        address,
        strings.eventMapsAppleMaps,
        strings.eventMapsGoogleMaps,
        strings.eventMapsWaze,
        strings.eventMapsCopyAddress,
        strings.eventMapsCancel,
      ]);
      await tester.tap(find.text(strings.eventMapsWaze));
      await tester.pumpAndSettle();
      expect(world.maps.opened.single, (
        app: MapsApp.waze,
        address: address,
        directions: false,
      ));

      await tapDirections(tester);
      await tester.tap(find.text(strings.eventMapsGoogleMaps));
      await tester.pumpAndSettle();
      expect(world.maps.opened.last, (
        app: MapsApp.googleMaps,
        address: address,
        directions: true,
      ));
    });

    testWidgets('Copy address copies it and says so', (tester) async {
      final copied = watchClipboard(tester);
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tapAddress(tester);
      await tester.tap(find.text(strings.eventMapsCopyAddress));
      await seeToast(tester, strings.eventAddressCopied);
      expect(copied, [address]);
    });

    testWidgets('an app that doesn\'t open: the address is copied and the '
        'toast says so', (tester) async {
      final copied = watchClipboard(tester);
      final world = EventWorld(alex);
      world.maps.opens = false;
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tapAddress(tester);
      await tester.tap(find.text(strings.eventMapsAppleMaps));
      await seeToast(tester, strings.eventMapsFailed);
      expect(copied, [address]);
    });
  });

  group('on Android', () {
    testWidgets('the address and Directions go to the phone\'s own chooser, '
        'with no sheet of ours', (tester) async {
      final world = EventWorld(alex);
      world.maps.hasSystemChooser = true;
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tapAddress(tester);
      await tapDirections(tester);
      expect(sheet, findsNothing);
      expect(world.maps.chooser, [address, address]);
    });

    testWidgets('a long press on the address copies it, as Copy address', (
      tester,
    ) async {
      final copied = watchClipboard(tester);
      final world = EventWorld(alex);
      world.maps.hasSystemChooser = true;
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tester.longPress(onEvent(find.text(address)));
      await seeToast(tester, strings.eventAddressCopied);
      expect(copied, [address]);
      expect(world.maps.chooser, isEmpty);
    });

    testWidgets('no maps app at all: the address is copied and the toast '
        'says so', (tester) async {
      final copied = watchClipboard(tester);
      final world = EventWorld(alex);
      world.maps
        ..hasSystemChooser = true
        ..opens = false;
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      await tester.tap(onEvent(find.text(address)));
      await seeToast(tester, strings.eventMapsFailed);
      expect(copied, [address]);
    });
  });

  testWidgets('a place with no address: nothing to tap, no Directions', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(address: null);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.text(strings.eventDirections)), findsNothing);
    await tester.tap(onEvent(find.text('Jordan’s place')));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(world.maps.opened, isEmpty);
    expect(world.maps.chooser, isEmpty);
  });
}
