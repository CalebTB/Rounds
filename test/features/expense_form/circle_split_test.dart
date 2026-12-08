// A cost on a circle's event (Sprint 16.5): the event is seen only by the
// circle's people, so its cost is split only between them, the payer
// always among them, still starting with those going picked. A cost on a
// group's event offers the whole group, as before.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/expense_form/circle_split.dart';
import 'package:rounds/features/expense_form/expense_event_choice.dart';
import 'package:rounds/features/expense_form/split_tile.dart';

import '../../support/app_harness.dart';
import 'expense_form_kit.dart';

final casey = testPeople[4];
final outOfCircle = ['Alex', 'Morgan', 'Taylor'];

/// Climbers: Sam, Jordan, Riley and Casey.
Circle climbers() => Circle(
  id: 'circle-climbers',
  name: 'Climbers',
  creatorId: sam.id,
  memberIds: [sam.id, jordan.id, riley.id, casey.id],
);

/// Bouldering, for Climbers, next Saturday, Jordan going; Sam's circles
/// read with Climbers in them unless [circleRead] is false.
String addBouldering(ExpenseWorld world, {bool circleRead = true}) {
  if (circleRead) world.circles.circles[world.groupId] = [climbers()];
  final id = world.events.addEvent(
    groupId: world.groupId,
    creatorId: sam.id,
    title: 'Bouldering',
    start: const StartsOn(CalendarDay(2026, 12, 5)),
    circleId: 'circle-climbers',
  );
  world.events.putAnswer(id, jordan.id, RsvpResponse.going);
  world.money.eventTitles[id] = 'Bouldering';
  return id;
}

List<String> tileLabels(WidgetTester tester) => [
  for (final tile in tester.widgetList<SplitTile>(find.byType(SplitTile)))
    tile.label,
];

void main() {
  // No pay links question before the first cost.
  setUp(() => freshPhone({'pay_links_asked:${sam.id}': true}));

  testWidgets('opened from a circle\'s event, only the circle\'s people are '
      'offered, with those going and the payer picked', (tester) async {
    final world = ExpenseWorld();
    final bouldering = addBouldering(world);
    await world.pump(tester);
    await openAdd(tester, eventId: bouldering);

    expect(tileLabels(tester), [
      strings.expenseFormYou,
      'Jordan',
      'Riley',
      'Casey',
    ]);
    for (final name in outOfCircle) {
      expect(tileOf(name), findsNothing, reason: name);
    }
    expect(picked(tester, strings.expenseFormYou), isTrue);
    expect(picked(tester, 'Jordan'), isTrue);
    expect(picked(tester, 'Riley'), isFalse);
    expect(picked(tester, 'Casey'), isFalse);
  });

  testWidgets('picking a circle\'s event cuts the tiles to the circle, and '
      'a group\'s event after it brings the whole group back', (tester) async {
    final world = ExpenseWorld();
    addBouldering(world);
    await world.pump(tester);
    await openAdd(tester);

    await pickEvent(tester, 'Bouldering');
    expect(tileLabels(tester), hasLength(4));
    for (final name in outOfCircle) {
      expect(tileOf(name), findsNothing, reason: name);
    }

    await pickEvent(tester, 'Friendsgiving');
    expect(tileLabels(tester), hasLength(testPeople.length));
    expect(picked(tester, strings.expenseFormYou), isTrue);
    expect(picked(tester, 'Jordan'), isTrue);
    expect(picked(tester, 'Alex'), isTrue);
    expect(picked(tester, 'Riley'), isFalse);
  });

  testWidgets('a cost sent on a circle\'s event goes to the people picked '
      'in it', (tester) async {
    final world = ExpenseWorld();
    final bouldering = addBouldering(world);
    await world.pump(tester);
    await openAdd(tester, eventId: bouldering);
    await typeAmount(tester, '40');
    await typeNote(tester, 'Gym passes');
    await tapShown(tester, tileOf('Casey'));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await showMainButton(tester);
    await tapShown(tester, mainButton);

    final sent = world.money.stored(firstNewExpenseId)!;
    expect(sent.eventId, bouldering);
    expect(
      {for (final share in sent.shares) share.personId},
      {sam.id, jordan.id, casey.id},
    );
  });

  testWidgets('with the circle gone from Sam\'s circles, only those going '
      'and the payer are offered', (tester) async {
    final world = ExpenseWorld();
    final bouldering = addBouldering(world, circleRead: false);
    await world.pump(tester);
    await openAdd(tester, eventId: bouldering);
    expect(tileLabels(tester), [strings.expenseFormYou, 'Jordan']);
  });

  testWidgets('changing a cost on a circle\'s event offers only the '
      'circle\'s people', (tester) async {
    final world = ExpenseWorld();
    final bouldering = addBouldering(world);
    const id = 'expense-passes';
    world.money.split(
      id: id,
      eventId: bouldering,
      eventTitle: 'Bouldering',
      payerId: sam.id,
      amountCents: 4000,
      note: 'Gym passes',
      people: [sam.id, jordan.id],
    );
    await world.pump(tester);
    await openChange(tester, id);

    expect(tileLabels(tester), [
      strings.expenseFormYou,
      'Jordan',
      'Riley',
      'Casey',
    ]);
    expect(picked(tester, 'Jordan'), isTrue);
    expect(picked(tester, 'Riley'), isFalse);
  });

  group('circleSplitIds', () {
    const groupEvent = ExpenseEventChoice(
      id: 'e1',
      title: 'Friendsgiving',
      goingIds: ['a'],
    );
    const circleEvent = ExpenseEventChoice(
      id: 'e2',
      title: 'Bouldering',
      goingIds: ['jordan'],
      circleId: 'circle-climbers',
    );

    test('a group\'s event, or none yet, allows anyone', () {
      expect(circleSplitIds(groupEvent, [climbers()], payerId: 'p'), isNull);
      expect(circleSplitIds(null, [climbers()], payerId: 'p'), isNull);
    });

    test('a circle\'s event allows its members and the payer', () {
      expect(circleSplitIds(circleEvent, [climbers()], payerId: 'p'), {
        ...climbers().memberIds,
        'p',
      });
    });

    test('a circle not among the person\'s allows those going and the '
        'payer', () {
      expect(circleSplitIds(circleEvent, const [], payerId: 'p'), {
        'jordan',
        'p',
      });
    });
  });
}
