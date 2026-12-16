// The crew chat's + (Caleb, Dec 16, 2026): Make an event opens New event
// and Start a date poll opens Start a poll, for the crew, with no banner;
// sending makes it and writes its line in the crew chat
// (`mark_made_in_crew_chat`), where it lands as its card; Cancel makes
// nothing and writes nothing.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/start_in_crew_chat.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_polls_repository.dart';
import '../../support/real_font.dart';
import '../event_form/event_form_support.dart'
    show createScreen, nameField, pickDayOnAndroid, tapShown, textIn, type;
import '../poll_form/poll_form_support.dart'
    show addDayOnAndroid, dayTiles, pollScreen;
import '../split/split_kit.dart' show tapShownSettled;
import 'forms_kit.dart';

/// Starts [made] from The Usuals' crew chat's + over the app's tabs, with
/// [lines] for its line, and settles.
Future<Started> _startIn(
  WidgetTester tester,
  BoardWorld world,
  ChatMade made,
  MarkedLines lines,
) async {
  final started = Started();
  unawaited(
    startInCrewChat(
      tester.element(find.byType(AppTabBar)),
      groupId: world.groupId,
      made: made,
      marker: markerOver(lines),
    ).then((done) => started.made = done),
  );
  await tester.pumpAndSettle();
  return started;
}

void main() {
  setUpAll(loadRoboto);

  group('Make an event', () {
    testWidgets('opens New event for The Usuals, empty, with no banner', (
      tester,
    ) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);

      await _startIn(tester, world, ChatMade.event, MarkedLines());

      expect(createScreen, findsOneWidget);
      expect(find.text(strings.fromYourMessage), findsNothing);
      expect(textIn(tester, nameField), isEmpty);
      expect(find.text(strings.eventFormSendTo('The Usuals')), findsWidgets);
    });

    testWidgets('Who\'s it for never offers just a guest list, since the '
        'card goes in the group\'s chat', (tester) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);

      await _startIn(tester, world, ChatMade.event, MarkedLines());
      await tapShown(tester, find.byType(WhosItForField));

      expect(find.text(strings.whosItForGroupLine), findsOneWidget);
      expect(find.text(strings.whosItForGuestList), findsNothing);
    });

    testWidgets('sending makes the event in The Usuals, Sam hosting, and '
        'writes its line in the crew chat', (tester) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);
      final lines = MarkedLines();

      final started = await _startIn(tester, world, ChatMade.event, lines);
      await type(tester, nameField, 'Lake day');
      await pickDayOnAndroid(tester, 30);
      await tapShownSettled(
        tester,
        find.text(strings.eventFormSendTo('The Usuals')).last,
      );

      final made = world.events.created.single;
      expect(made.groupId, world.groupId);
      expect(made.draft.title, 'Lake day');
      final event = (await world.events.event(made.eventId)).event;
      expect(event.creatorId, sam.id);
      expect(createScreen, findsNothing);
      expect(started.made, isTrue);
      expect(lines.marks, isEmpty);
      expect(lines.crewMarks, [
        (groupId: world.groupId, made: ChatMade.event, madeId: made.eventId),
      ]);
    });

    testWidgets('Cancel makes nothing and writes nothing', (tester) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);
      final lines = MarkedLines();

      final started = await _startIn(tester, world, ChatMade.event, lines);
      await tapShownSettled(tester, find.text(strings.topBarCancel));

      expect(createScreen, findsNothing);
      expect(started.made, isFalse);
      expect(world.events.created, isEmpty);
      expect(lines.crewMarks, isEmpty);
    });

    testWidgets('a line that can\'t be written yet leaves the event made', (
      tester,
    ) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);
      final lines = MarkedLines()
        ..failures.addAll([
          ChatPlanProblem.unreachable,
          ChatPlanProblem.unreachable,
        ]);

      final started = await _startIn(tester, world, ChatMade.event, lines);
      await type(tester, nameField, 'Lake day');
      await pickDayOnAndroid(tester, 30);
      await tapShownSettled(
        tester,
        find.text(strings.eventFormSendTo('The Usuals')).last,
      );
      await tester.pumpAndSettle();

      final made = world.events.created.single;
      expect(started.made, isTrue);
      // The marker tried again on its own, and the third try wrote it.
      expect(lines.crewMarks, [
        (groupId: world.groupId, made: ChatMade.event, madeId: made.eventId),
      ]);
    });
  });

  group('Start a date poll', () {
    testWidgets('opens Start a poll for The Usuals, empty, with no banner', (
      tester,
    ) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world);

      await _startIn(tester, world, ChatMade.poll, MarkedLines());

      expect(pollScreen, findsOneWidget);
      expect(find.text(strings.fromYourMessage), findsNothing);
      expect(dayTiles, findsNothing);
      expect(find.text(strings.pollFormSendTo('The Usuals')), findsWidgets);
    });

    testWidgets('sending makes the poll for The Usuals and writes its line '
        'in the crew chat', (tester) async {
      final world = BoardWorld(money: false);
      final polls = FakePollsRepository(world.events);
      await pumpWorld(tester, world, polls: polls);
      final lines = MarkedLines();

      final started = await _startIn(tester, world, ChatMade.poll, lines);
      await type(tester, nameField, 'Game night');
      await addDayOnAndroid(tester, 29);
      await addDayOnAndroid(tester, 30);
      await tapShownSettled(
        tester,
        find.text(strings.pollFormSendTo('The Usuals')).last,
      );

      final sent = polls.created.single;
      expect(sent.groupId, world.groupId);
      expect(sent.draft.title, 'Game night');
      expect(pollScreen, findsNothing);
      expect(started.made, isTrue);
      expect(lines.crewMarks, [
        (groupId: world.groupId, made: ChatMade.poll, madeId: sent.eventId),
      ]);
    });

    testWidgets('Cancel makes nothing and writes nothing', (tester) async {
      final world = BoardWorld(money: false);
      final polls = FakePollsRepository(world.events);
      await pumpWorld(tester, world, polls: polls);
      final lines = MarkedLines();

      final started = await _startIn(tester, world, ChatMade.poll, lines);
      await tapShownSettled(tester, find.text(strings.topBarCancel));

      expect(pollScreen, findsNothing);
      expect(started.made, isFalse);
      expect(polls.created, isEmpty);
      expect(lines.crewMarks, isEmpty);
    });
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final made in [ChatMade.event, ChatMade.poll]) {
      testWidgets('${made.name}: it holds on a ${phone.name} at the largest '
          'text', (tester) async {
        final world = BoardWorld(money: false);
        await pumpWorld(
          tester,
          world,
          phone: phone,
          textScale: largestTextScale,
        );
        await _startIn(tester, world, made, MarkedLines());
        expect(
          made == ChatMade.event ? createScreen : pollScreen,
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
