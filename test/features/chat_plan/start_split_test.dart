// Chat piece 4, Part C, Done when 3 and 8: Split it from "I paid $40 for
// ice and drinks" opens Split the cost with the banner, Ice and drinks,
// $40.00 and the people Going (Who came after the event); splitting adds
// one cost with Sam paying, as money-1's split does, and writes its line;
// backing out makes nothing and writes nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/start_split.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/split/split_share_tile.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../events/events_support.dart';
import '../split/split_kit.dart';
import 'forms_kit.dart';

const _paid = r'I paid $40 for ice and drinks';

/// Sam's world with pay links, so no sheet asks for them first, and
/// Taco night last night, Sam hosting, four Going.
BoardWorld _world() {
  final world = BoardWorld(money: false);
  world.money.putPayLinks(
    sam.id,
    const PayLinks(venmo: 'sam-r', cashApp: null, zelle: null),
  );
  return world;
}

String _tacoNight(BoardWorld world) => world.add(
  'Taco night',
  central(const CalendarDay(2026, 11, 27), 19),
  answers: {
    sam: RsvpResponse.going,
    jordan: RsvpResponse.going,
    alex: RsvpResponse.going,
    riley: RsvpResponse.maybe,
    casey: RsvpResponse.going,
  },
);

void main() {
  setUpAll(loadRoboto);

  testWidgets('before the event: the banner, what it was for, the total '
      'and the people Going, Sam first as the one who paid', (tester) async {
    final world = _world();
    await world.pump(tester);
    final lines = MarkedLines();

    await startOn(
      tester,
      world,
      StartSplit(marker: markerOver(lines)),
      messageIn(EventChatRoom(world.ids!.pizza), _paid),
    );

    expect(splitScreen, findsOneWidget);
    expect(find.text(strings.fromYourMessage), findsOneWidget);
    expect(find.text(_paid), findsOneWidget);
    expect(find.text('Ice and drinks'), findsOneWidget);
    expect(find.text(r'$40.00'), findsOneWidget);
    // Pizza + Mario Kart: Sam, Jordan, Alex, Riley and Casey Going.
    expect(find.text(strings.splitGoing(5).toUpperCase()), findsOneWidget);
    expect(find.text(strings.splitNoteGoing('Rounds')), findsOneWidget);
    expect(find.text(strings.splitButton(r'$40', 5)), findsWidgets);
    expect(
      find.text(strings.splitPaid(r'$8.00')),
      findsOneWidget,
      reason: 'Sam paid, and is first',
    );
  });

  testWidgets('after the event: Who came', (tester) async {
    final world = _world();
    final taco = _tacoNight(world);
    await world.pump(tester);

    await startOn(
      tester,
      world,
      StartSplit(marker: markerOver(MarkedLines())),
      messageIn(EventChatRoom(taco), _paid),
    );

    expect(find.text(strings.splitWhoCame(4).toUpperCase()), findsOneWidget);
    expect(find.text(strings.splitNote('Rounds')), findsOneWidget);
    expect(
      find.widgetWithText(SplitShareTile, 'Riley'),
      findsNothing,
      reason: 'a maybe',
    );
  });

  testWidgets('splitting adds one cost, Sam paying, and writes its line '
      'under the message', (tester) async {
    final world = _world();
    final taco = _tacoNight(world);
    await world.pump(tester);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartSplit(marker: markerOver(lines)),
      messageIn(EventChatRoom(taco), _paid),
    );
    await tapShownSettled(tester, buttonOf(strings.splitButton(r'$40', 4)));

    final added = await world.money.eventCosts(taco);
    final expense = added.single;
    expect(expense.payerId, sam.id);
    expect(expense.amountCents, 4000);
    expect(expense.note, 'Ice and drinks');
    expect(
      {for (final share in expense.shares) share.personId},
      {sam.id, jordan.id, alex.id, casey.id},
    );
    expect(splitScreen, findsNothing);
    expect(started.made, isTrue);
    expect(lines.marks, [
      (messageId: 'message-1', made: ChatMade.cost, madeId: expense.id),
    ]);
  });

  testWidgets('a line that can\'t be written at first is tried again', (
    tester,
  ) async {
    final world = _world();
    final taco = _tacoNight(world);
    await world.pump(tester);
    final lines = MarkedLines()
      ..failures.addAll([
        ChatPlanProblem.unreachable,
        ChatPlanProblem.unreachable,
      ]);

    final started = await startOn(
      tester,
      world,
      StartSplit(marker: markerOver(lines)),
      messageIn(EventChatRoom(taco), _paid),
    );
    await tapShownSettled(tester, buttonOf(strings.splitButton(r'$40', 4)));
    await tester.pumpAndSettle();

    expect(started.made, isTrue);
    expect(lines.marks, hasLength(1));
  });

  testWidgets('Cancel makes nothing and writes no line', (tester) async {
    final world = _world();
    final taco = _tacoNight(world);
    await world.pump(tester);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartSplit(marker: markerOver(lines)),
      messageIn(EventChatRoom(taco), _paid),
    );
    await tapShownSettled(tester, find.text(strings.topBarCancel));

    expect(splitScreen, findsNothing);
    expect(started.made, isFalse);
    expect(await world.money.eventCosts(taco), isEmpty);
    expect(lines.marks, isEmpty);
  });

  testWidgets('a friend\'s message, a crew chat or a cancelled event opens '
      'nothing', (tester) async {
    final world = _world();
    final gone = world.add(
      'Trivia night',
      central(december(8), 19),
      cancelled: true,
    );
    await world.pump(tester);
    final split = StartSplit(marker: markerOver(MarkedLines()));

    for (final source in [
      messageIn(EventChatRoom(world.ids!.pizza), _paid, author: jordan),
      messageIn(GroupChatRoom(world.groupId), _paid),
      messageIn(EventChatRoom(gone), _paid),
    ]) {
      final started = await startOn(tester, world, split, source);
      expect(splitScreen, findsNothing, reason: source.room.toString());
      expect(started.made, isFalse);
    }
  });

  test('Split it is ready', () {
    expect(const StartSplit().ready, isTrue);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('it holds on a ${phone.name} at the largest text', (
      tester,
    ) async {
      final world = _world();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        money: world.money,
        clock: world.clock,
        phone: phone,
        textScale: largestTextScale,
      );
      await startOn(
        tester,
        world,
        const StartSplit(),
        messageIn(EventChatRoom(world.ids!.pizza), _paid),
      );
      expect(splitScreen, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
