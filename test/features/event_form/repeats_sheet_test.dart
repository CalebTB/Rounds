// Repeats on Create event and Edit event (MvpCreateRepeats,
// MvpCreateRepeatsCustom; Motion 19 · Tile pick): six tiles, the row
// behind taking each pick, Custom's switch and stepper, and what is sent.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/repeat_tile.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

Finder get repeatsRow =>
    find.widgetWithText(AppListRow, strings.eventFormRepeatsLabel);

Finder tile(String title) => find.widgetWithText(RepeatTile, title);

/// The tiles' titles and second lines, in order, and which is picked.
List<(String, String, bool)> tiles(WidgetTester tester) => [
  for (final tile in tester.widgetList<RepeatTile>(find.byType(RepeatTile)))
    (tile.title, tile.note, tile.picked),
];

Future<void> openRepeats(WidgetTester tester) => tapShown(tester, repeatsRow);

Future<void> closeSheet(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppSheetPanel),
      matching: find.bySemanticsLabel(
        MaterialLocalizations.of(
          tester.element(find.byType(AppSheetPanel)),
        ).closeButtonLabel,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get stepper => find.byType(AppStepper);
Finder get unitSwitch => find.byType(AppViewSwitch<RepeatUnit>);

Future<void> step(WidgetTester tester, String label, {int times = 1}) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Create: Repeats reads Never, and with no day yet the tiles '
      'say what they mean without one', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(valueOf(tester, repeatsRow), strings.eventRepeatNever);

    await openRepeats(tester);
    final sheet = find.byType(AppSheetPanel);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text(strings.eventRepeatsTitle),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.eventRepeatsNote), findsOneWidget);
    expect(tiles(tester), [
      ('Never', 'Just this once', true),
      ('Every week', 'Same day each week', false),
      ('Every 2 weeks', 'Every other week', false),
      ('Every month', 'Once a month', false),
      ('Every year', 'Once a year', false),
      ('Custom', 'Set your own', false),
    ]);
    expect(stepper, findsNothing);
  });

  testWidgets('a pick sets the row behind at once and the sheet stays up '
      'until it is closed; the second lines follow the event\'s day', (
    tester,
  ) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    expect(valueOf(tester, repeatsRow), strings.eventRepeatNever);

    await openRepeats(tester);
    // Saturday, Dec 12.
    expect(tiles(tester), [
      ('Never', 'Just this once', true),
      ('Every week', 'On Saturdays', false),
      ('Every 2 weeks', 'Every other Saturday', false),
      ('Every month', 'Second Saturday', false),
      ('Every year', 'On Dec 12', false),
      ('Custom', 'Set your own', false),
    ]);

    await tester.tap(tile('Every week'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSheetPanel), findsOneWidget);
    expect(tiles(tester).where((tile) => tile.$3).single.$1, 'Every week');
    expect(valueOf(tester, repeatsRow), 'Every week');

    await tester.tap(tile('Every 2 weeks'));
    await tester.pumpAndSettle();
    expect(tiles(tester).where((tile) => tile.$3).single.$1, 'Every 2 weeks');
    await closeSheet(tester);
    expect(find.byType(AppSheetPanel), findsNothing);
    expect(valueOf(tester, repeatsRow), 'Every 2 weeks');
    expect(mainButtonEnabled(tester), isTrue);
  });

  testWidgets('Custom opens Days, Weeks, Months and Every under the grid, '
      'from 1 to app_config\'s repeat_every_max', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    await openRepeats(tester);

    await tester.tap(tile('Custom'));
    await tester.pumpAndSettle();
    expect(unitSwitch, findsOneWidget);
    expect(stepper, findsOneWidget);
    // It opens on every 3 weeks, as MvpCreateRepeatsCustom draws it.
    expect(tester.widget<AppStepper>(stepper).value, 3);
    expect(
      tester.widget<AppViewSwitch<RepeatUnit>>(unitSwitch).picked,
      RepeatUnit.week,
    );
    expect(tiles(tester).last, ('Custom', 'Every 3 weeks', true));
    expect(valueOf(tester, repeatsRow), 'Every 3 weeks');

    await tester.tap(
      find.descendant(of: unitSwitch, matching: find.text('Days')),
    );
    await tester.pumpAndSettle();
    expect(valueOf(tester, repeatsRow), 'Every 3 days');

    await step(tester, strings.stepperMore, times: 9);
    final most = tester.widget<AppStepper>(stepper);
    expect(most.value, 12);
    expect(most.max, world.limits.events.repeatEveryMax);
    await step(tester, strings.stepperMore);
    expect(tester.widget<AppStepper>(stepper).value, 12);

    await step(tester, strings.stepperFewer, times: 11);
    expect(tester.widget<AppStepper>(stepper).value, 1);
    await step(tester, strings.stepperFewer);
    expect(tester.widget<AppStepper>(stepper).value, 1);
    expect(valueOf(tester, repeatsRow), 'Every day');
    // Custom stays picked at every 1 day, though no tile is that.
    expect(tiles(tester).last, ('Custom', 'Every day', true));

    // Another tile folds Custom away; back to Custom finds it as it was.
    await tester.tap(tile('Never'));
    await tester.pumpAndSettle();
    expect(stepper, findsNothing);
    expect(valueOf(tester, repeatsRow), 'Never');
    await tester.tap(tile('Custom'));
    await tester.pumpAndSettle();
    expect(valueOf(tester, repeatsRow), 'Every day');
  });

  testWidgets('an event with a custom repeat opens on Custom, as it is', (
    tester,
  ) async {
    final world = FormWorld();
    final id = world.events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Book club',
      start: const StartsOn(december12),
      repeat: const EventRepeat(RepeatUnit.month, 2),
    );
    await world.pump(tester);
    await openEdit(tester, id);
    expect(valueOf(tester, repeatsRow), 'Every 2 months');
    await openRepeats(tester);
    expect(tiles(tester).last, ('Custom', 'Every 2 months', true));
    expect(
      tester.widget<AppViewSwitch<RepeatUnit>>(unitSwitch).picked,
      RepeatUnit.month,
    );
    expect(tester.widget<AppStepper>(stepper).value, 2);
  });

  group('update_event always sends the repeat', () {
    testWidgets('a change to the name alone still sends the event\'s repeat, '
        'and the phone\'s zone name', (tester) async {
      final world = FormWorld();
      final id = world.events.addEvent(
        groupId: world.groupId,
        creatorId: sam.id,
        title: 'Game night',
        start: const StartsOn(december12),
        repeat: EventRepeat.weekly,
      );
      await world.pump(tester);
      await openEdit(tester, id);
      expect(valueOf(tester, repeatsRow), 'Every week');
      await type(tester, nameField, 'Game night!');
      await tapShown(tester, mainButton);

      final sent = world.events.updated.single;
      expect(sent.draft.repeat, EventRepeat.weekly);
      expect(sent.zoneName, 'America/Chicago');
      expect(world.events.eventWith(id)!.repeat, EventRepeat.weekly);
    });

    testWidgets('setting Never sends no repeat, which ends the series', (
      tester,
    ) async {
      final world = FormWorld();
      final id = world.events.addEvent(
        groupId: world.groupId,
        creatorId: sam.id,
        title: 'Game night',
        start: const StartsOn(december12),
        repeat: EventRepeat.monthly,
      );
      await world.pump(tester);
      await openEdit(tester, id);
      await openRepeats(tester);
      await tester.tap(tile('Never'));
      await tester.pumpAndSettle();
      await closeSheet(tester);
      await tapShown(tester, mainButton);

      expect(world.events.updated.single.draft.repeat, isNull);
      expect(world.events.eventWith(id)!.repeat, isNull);
    });
  });

  testWidgets('Create sends the repeat picked and the phone\'s zone name', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Book club');
    // Monday, Nov 30: the month's fifth Monday, which repeats on the last.
    await pickDayOnAndroid(tester, 30);
    await openRepeats(tester);
    expect(tiles(tester)[3], ('Every month', 'Last Monday', false));
    await tester.tap(tile('Every month'));
    await tester.pumpAndSettle();
    await closeSheet(tester);
    await tapShown(tester, mainButton);

    final sent = world.events.created.single;
    expect(sent.draft.repeat, EventRepeat.monthly);
    expect(sent.zoneName, 'America/Chicago');
  });
}
