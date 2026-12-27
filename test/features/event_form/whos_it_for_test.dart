// Who's it for on New event (V2CircleWho, V2CircleCreate; Sprint 16.5):
// the first field picks the group or one of its circles, the button names
// the circle, and the circle goes with the event. From Sprint 17 it shows
// with no circles too, since the group plus guests and just a guest list
// are always there (whos_it_for_guests_test.dart). Edit can't change who
// an event is for.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';
import 'package:rounds/features/event_form/whos_it_for_row.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

void main() {
  Circle climbers() => Circle(
    id: 'circle-climbers',
    name: 'Climbers',
    creatorId: sam.id,
    memberIds: [for (final person in testPeople.take(4)) person.id],
  );
  Circle bookClub() => Circle(
    id: 'circle-book',
    name: 'Book club',
    creatorId: jordan.id,
    memberIds: [sam.id, jordan.id, testPeople[4].id],
  );

  FormWorld withCircles() {
    final world = FormWorld();
    world.circles.circles[world.groupId] = [climbers(), bookClub()];
    return world;
  }

  Finder whoRow() => find.byType(WhosItForField);
  String buttonLabel(WidgetTester tester) =>
      tester.widget<AppButton>(mainButton).label;

  Future<void> fillIn(WidgetTester tester) async {
    await type(tester, nameField, 'Bouldering');
    await pickDayOnAndroid(tester, 30);
  }

  Future<void> openNewEventFor(WidgetTester tester, String circleId) async {
    routerOf(tester).go(AppRoutes.home);
    await tester.pumpAndSettle();
    routerOf(tester).push(AppRoutes.newEventFor(circleId));
    await tester.pumpAndSettle();
  }

  testWidgets('with no circles in the group Who\'s it for still comes first, '
      'on the group, and Send goes to the group', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    expect(whoRow(), findsOneWidget);
    expect(
      find.descendant(of: whoRow(), matching: find.text('The Usuals')),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));
    await fillIn(tester);
    await tapShown(tester, mainButton);
    expect(world.events.createdCircleIds, [null]);
    expect(world.events.createdGuestsOn, [false]);
    expect(world.events.created.single.groupId, world.groupId);
  });

  testWidgets('with circles, Who\'s it for comes first on the group, and its '
      'sheet lists the group and each circle with its words', (tester) async {
    final world = withCircles();
    await world.pump(tester);
    await openCreate(tester);
    expect(whoRow(), findsOneWidget);
    expect(
      tester.getTopLeft(whoRow()).dy,
      lessThan(tester.getTopLeft(nameField).dy),
    );
    expect(
      find.descendant(of: whoRow(), matching: find.text('The Usuals')),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));

    await tapShown(tester, whoRow());
    final rows = find.byType(WhosItForRow);
    expect(rows, findsNWidgets(5));
    expect(find.text(strings.whosItForGroupLine), findsOneWidget);
    expect(
      find.text(strings.whosItForCircleLine('The Usuals', 4)),
      findsOneWidget,
    );
    expect(
      find.text(strings.whosItForCircleLine('The Usuals', 3)),
      findsOneWidget,
    );
    final picked = tester.widgetList<WhosItForRow>(rows).toList();
    expect(
      [for (final row in picked) row.name],
      [
        'The Usuals',
        'Climbers',
        'Book club',
        strings.whosItForGroupAndGuests('The Usuals'),
        strings.whosItForGuestList,
      ],
    );
    expect(
      [for (final row in picked) row.picked],
      [true, false, false, false, false],
    );
    expect(
      find.bySemanticsLabel(RegExp(strings.whosItForPicked)),
      findsOneWidget,
    );
  });

  testWidgets('picking a circle names it on the row and the button, and '
      'Send sends the event to just that circle', (tester) async {
    final world = withCircles();
    await world.pump(tester);
    await openCreate(tester);
    await fillIn(tester);
    await tapShown(tester, whoRow());
    await tester.tap(find.text('Climbers'));
    await tester.pumpAndSettle();

    expect(find.byType(WhosItForRow), findsNothing);
    expect(
      find.descendant(of: whoRow(), matching: find.text('Climbers')),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.whosItForSendTo('Climbers'));
    await tapShown(tester, mainButton);
    expect(world.events.createdCircleIds, ['circle-climbers']);
    expect(
      world.events.eventWith(firstNewEventId)!.circleId,
      'circle-climbers',
    );
  });

  testWidgets('picking the group again sends it to everyone', (tester) async {
    final world = withCircles();
    await world.pump(tester);
    await openCreate(tester);
    await fillIn(tester);
    await tapShown(tester, whoRow());
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    await tapShown(tester, whoRow());
    await tester.tap(find.text('The Usuals').last);
    await tester.pumpAndSettle();
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));
    await tapShown(tester, mainButton);
    expect(world.events.createdCircleIds, [null]);
  });

  testWidgets('New event for a circle opens with that circle picked', (
    tester,
  ) async {
    final world = withCircles();
    await world.pump(tester);
    await openNewEventFor(tester, 'circle-book');
    expect(
      find.descendant(of: whoRow(), matching: find.text('Book club')),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.whosItForSendTo('Book club'));
    await fillIn(tester);
    await tapShown(tester, mainButton);
    expect(world.events.createdCircleIds, ['circle-book']);
  });

  testWidgets('New event for a circle that is gone opens on the group', (
    tester,
  ) async {
    final world = withCircles();
    await world.pump(tester);
    await openNewEventFor(tester, 'circle-deleted');
    expect(
      find.descendant(of: whoRow(), matching: find.text('The Usuals')),
      findsOneWidget,
    );
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));
  });

  testWidgets('a circle gone by the time it sends puts it back on the group '
      'and says so, sending nothing more', (tester) async {
    final world = withCircles();
    world.events.createFailure = const EventsFailure(EventsProblem.notFound);
    await world.pump(tester);
    await openCreate(tester);
    await fillIn(tester);
    await tapShown(tester, whoRow());
    await tester.tap(find.text('Climbers'));
    await tester.pumpAndSettle();
    await tapShown(tester, mainButton);

    expect(world.events.createdCircleIds, ['circle-climbers']);
    expect(find.text(strings.whosItForCircleGone), findsOneWidget);
    expect(buttonLabel(tester), strings.eventFormSendTo('The Usuals'));
    expect(
      find.descendant(of: whoRow(), matching: find.text('The Usuals')),
      findsOneWidget,
    );
  });

  testWidgets('Edit can\'t change who an event is for: no Who\'s it for row', (
    tester,
  ) async {
    final world = withCircles();
    final eventId = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, eventId);
    expect(editScreen, findsOneWidget);
    expect(whoRow(), findsNothing);
    expect(find.text(strings.whosItForLabel), findsNothing);
  });

  testWidgets('Who\'s it for holds on the smallest phone at the largest text', (
    tester,
  ) async {
    final world = withCircles();
    await world.pump(tester, phone: smallestPhone, textScale: largestTextScale);
    await openCreate(tester);
    await tapShown(tester, whoRow());
    expect(find.byType(WhosItForRow), findsNWidgets(5));
    expect(tester.takeException(), isNull);
    await tapShown(tester, find.text('Book club'));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    // This tall, the button gives way and comes after the fields
    // (`PinnedActionBody`), scrolled to.
    await tester.dragUntilVisible(
      find.widgetWithText(AppButton, strings.whosItForSendTo('Book club')),
      find.byType(Scrollable).first,
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.whosItForSendTo('Book club')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
