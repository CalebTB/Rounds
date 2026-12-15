// Cost per person on New event and Edit event (money-1, Build 1;
// V2CostCreate): one optional row under Repeats, in the same group, "None"
// until set and "About $15" once it is; its sheet types the amount as Add
// expense does; Done sets it, $0.00 or Remove takes it away; and the form
// sends it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/cost_amount_field.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

/// The Cost per person row.
Finder get costRow =>
    find.widgetWithText(AppListRow, strings.eventFormCostLabel);

/// Opens the sheet from the row.
Future<void> openCost(WidgetTester tester) => tapShown(tester, costRow);

/// Types [amount] into the sheet's amount, as the phone's keyboard does.
Future<void> typeCost(WidgetTester tester, String amount) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(CostAmountField),
      matching: find.byType(EditableText),
    ),
    amount,
  );
  await tester.pump();
}

Future<void> tapSheetButton(WidgetTester tester, String label) =>
    tapShown(tester, find.widgetWithText(AppButton, label).first);

/// Sam's Friendsgiving on December 12, with [cents] per person.
String samsEvent(FormWorld world, {int? cents}) => world.events.addEvent(
  groupId: world.groupId,
  creatorId: sam.id,
  title: 'Friendsgiving',
  start: const StartsOn(december12),
  costPerHeadCents: cents,
);

void main() {
  testWidgets('Create: the row sits under Repeats in the same group and '
      'reads None; the sheet sets "About \$15", and Send sends it', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);

    final group = find.ancestor(of: costRow, matching: find.byType(AppListGroup));
    expect(
      find.descendant(
        of: group,
        matching: find.text(strings.eventFormRepeatsLabel),
      ),
      findsOneWidget,
    );
    expect(valueOf(tester, costRow), strings.eventFormCostNone);

    await openCost(tester);
    expect(find.text(strings.eventCostSheetNote), findsOneWidget);
    // No Remove while there is nothing to remove.
    expect(find.text(strings.eventCostSheetRemove), findsNothing);
    await typeCost(tester, '15');
    await tapSheetButton(tester, strings.eventCostSheetDone);
    expect(valueOf(tester, costRow), 'About \$15');

    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);
    expect(world.events.created.single.draft.costPerHeadCents, 1500);
    expect(world.events.eventWith(firstNewEventId)!.costPerHeadCents, 1500);
  });

  testWidgets('Create with none sends none, and \$0.00 leaves it None', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await openCost(tester);
    await tapSheetButton(tester, strings.eventCostSheetDone);
    expect(valueOf(tester, costRow), strings.eventFormCostNone);

    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);
    expect(world.events.created.single.draft.costPerHeadCents, isNull);
  });

  testWidgets('Edit opens on the estimate, with cents; a change saves it', (
    tester,
  ) async {
    final world = FormWorld();
    final id = samsEvent(world, cents: 1250);
    await world.pump(tester);
    await openEdit(tester, id);
    expect(valueOf(tester, costRow), 'About \$12.50');

    await openCost(tester);
    expect(find.text('\$12.50'), findsOneWidget);
    await typeCost(tester, '20');
    await tapSheetButton(tester, strings.eventCostSheetDone);
    expect(valueOf(tester, costRow), 'About \$20');
    await tapShown(tester, mainButton);
    expect(world.events.updated.single.draft.costPerHeadCents, 2000);
    expect(world.events.eventWith(id)!.costPerHeadCents, 2000);
  });

  testWidgets('Edit: Remove clears it, which counts as a change, and the '
      'save takes it away', (tester) async {
    final world = FormWorld();
    final id = samsEvent(world, cents: 1500);
    await world.pump(tester);
    await openEdit(tester, id);
    expect(mainButtonEnabled(tester), isFalse, reason: 'nothing changed');

    await openCost(tester);
    await tapSheetButton(tester, strings.eventCostSheetRemove);
    expect(valueOf(tester, costRow), strings.eventFormCostNone);
    expect(mainButtonEnabled(tester), isTrue);
    await tapShown(tester, mainButton);
    // The repository sends 0 for none on an edit, which clears it.
    expect(world.events.updated.single.draft.costPerHeadCents, isNull);
    expect(world.events.eventWith(id)!.costPerHeadCents, isNull);
  });

  testWidgets('closing the sheet any other way keeps what the form had', (
    tester,
  ) async {
    final world = FormWorld();
    final id = samsEvent(world, cents: 1500);
    await world.pump(tester);
    await openEdit(tester, id);
    await openCost(tester);
    await typeCost(tester, '40');
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppIconButton && widget.semanticLabel == strings.sheetClose,
      ),
    );
    await tester.pumpAndSettle();
    expect(valueOf(tester, costRow), 'About \$15');
  });
}
