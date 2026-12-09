// Who's it for's Sprint 17 choices on New event (V2CreateWho,
// V2CreateWhoSheet, V2CreateOneOff): the group plus guests keeps "Send to"
// the group and makes the event take guests; just a guest list makes a
// one-off with no group, sends with "Create and share the link", opens
// the phone's share sheet with the link and switches into the one-off.
// Repeats, Bring list and Secret Santa stay for every choice.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';
import 'package:rounds/features/groups/selector/one_off_mark.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

void main() {
  Finder whoRow() => find.byType(WhosItForField);
  String buttonLabel(WidgetTester tester) =>
      tester.widget<AppButton>(mainButton).label;

  Future<void> fillIn(WidgetTester tester) async {
    await type(tester, nameField, 'Sam’s 30th');
    await pickDayOnAndroid(tester, 30);
  }

  Future<void> pick(WidgetTester tester, String choice) async {
    await tapShown(tester, whoRow());
    await tapShown(tester, find.text(choice));
  }

  testWidgets('the sheet offers the group plus guests and just a guest list, '
      'with their words', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, whoRow());
    expect(
      find.text(strings.whosItForGroupAndGuests('The Usuals')),
      findsOneWidget,
    );
    expect(find.text(strings.whosItForGroupAndGuestsLine), findsOneWidget);
    expect(find.text(strings.whosItForGuestList), findsOneWidget);
    expect(find.text(strings.whosItForGuestListLine), findsOneWidget);
    expect(find.byType(OneOffMark), findsOneWidget);
  });

  testWidgets('the group plus guests keeps Send to the group, and the event '
      'takes guests', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await pick(tester, strings.whosItForGroupAndGuests('The Usuals'));
    expect(
      find.descendant(
        of: whoRow(),
        matching: find.text(strings.whosItForGroupAndGuests('The Usuals')),
      ),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));
    expect(bringSwitch, findsOneWidget);
    expect(santaSwitch, findsOneWidget);
    await fillIn(tester);
    await tapShown(tester, mainButton);
    expect(world.events.created.single.groupId, world.groupId);
    expect(world.events.createdGuestsOn, [true]);
    expect(world.share.shared, isEmpty);
  });

  testWidgets('just a guest list makes a one-off, shares its link and '
      'switches into it', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await pick(tester, strings.whosItForGuestList);
    expect(
      find.descendant(
        of: whoRow(),
        matching: find.text(strings.whosItForGuestList),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: whoRow(), matching: find.byType(OneOffMark)),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.eventFormCreateAndShare);
    expect(bringSwitch, findsOneWidget);
    expect(santaSwitch, findsOneWidget);
    await fillIn(tester);
    await tapShown(tester, mainButton);

    expect(world.events.created.single.groupId, isNull);
    expect(world.events.createdGuestsOn, [true]);
    expect(world.oneOffs.linksAsked, [firstNewEventId]);
    expect(world.share.shared, [
      strings.oneOffShareMessage('Sam’s 30th', 'rounds://e/ABCD2345'),
    ]);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
  });

  testWidgets('when the link doesn\'t go out, the one-off still opens and '
      'a toast says so, with Retry', (tester) async {
    final world = FormWorld();
    world.share.error = Exception('no sheet');
    await world.pump(tester);
    await openCreate(tester);
    await pick(tester, strings.whosItForGuestList);
    await fillIn(tester);
    await tapShown(tester, mainButton);
    for (var i = 0; i < 5; i++) {
      await tester.pump(AppDurations.durationFast);
    }
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    expect(find.text(strings.oneOffShareFailed), findsOneWidget);

    world.share.error = null;
    await tester.tap(find.text(strings.toastRetry).hitTestable());
    await tester.pumpAndSettle();
    final message = strings.oneOffShareMessage(
      'Sam’s 30th',
      'rounds://e/ABCD2345',
    );
    expect(world.share.shared, [message, message]);
  });

  testWidgets('Cancel asks first once just a guest list is picked', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await pick(tester, strings.whosItForGuestList);
    await tapShown(tester, find.text(strings.topBarCancel));
    expect(find.text(strings.eventFormDiscardTitle), findsOneWidget);
  });

  testWidgets('the choices hold on the smallest phone at the largest text', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await openCreate(tester);
    await tapShown(tester, whoRow());
    expect(tester.takeException(), isNull);
    await tapShown(tester, find.text(strings.whosItForGuestList));
    expect(tester.takeException(), isNull);
  });
}
