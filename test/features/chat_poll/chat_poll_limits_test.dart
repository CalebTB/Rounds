// A longer poll (limits-1 Part C; Builds 4 and 5, Motion 75; Done when 2,
// 4 and 5): New poll takes as many choices as the chat's group has, 6, or
// 12 with Rounds+, and at that many Add a choice just goes, with nothing
// about Rounds+; the number follows the group's pass while the sheet is
// up; and a poll's card shows its first six choices, then "and 6 more
// choices", which opens the rest in place.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/button/fold_line.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_thread_view.dart';
import 'package:rounds/features/chat_poll/chat_poll_more.dart';
import 'package:rounds/features/chat_poll/chat_poll_sheet.dart';

import '../../support/app_harness.dart' show largestTextScale, smallestPhone;
import '../../support/fake_group_limits_repository.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'chat_poll_kit.dart';

/// "Which pie?" with [count] of the twelve, asked by Riley in [room].
ChatMessage askManyPies(ChatWorld world, ChatRoom room, int count) =>
    world.chatPolls.add(
      room: room,
      askerId: riley.id,
      question: whichPie,
      choices: twelvePies.take(count).toList(),
      sentAt: central(11, 28, 11, 50),
      id: 'p1',
      voted: {
        'Pumpkin': [alex.id, sam.id],
        if (count > 10) 'Peach': [jordan.id],
      },
    );

/// How much room the choices past the first six take.
double restHeight(WidgetTester tester) =>
    tester.getSize(find.byType(ChatPollMore)).height;

void main() {
  testWidgets('a free group\'s New poll takes six choices, as today: then '
      'Add a choice goes, and nothing names Rounds+ (Done when 2 and 4)', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openNewPoll(tester);

    await fillPoll(tester, whichPie, twelvePies.take(6).toList());

    expect(pollFields, findsNWidgets(7));
    expect(find.text('Add a choice'), findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(find.textContaining('Rounds+', findRichText: true), findsNothing);
    expect(sendPollButton(tester).onPressed, isNotNull);
  });

  testWidgets('with Rounds+ New poll takes twelve choices, each new one '
      'opening above Add a choice, and sends them all', (tester) async {
    final world = pollWorld();
    world.groupLimits.limits = fakePlusGroupLimits;
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openNewPoll(tester);

    await fillPoll(tester, whichPie, twelvePies.take(8).toList());
    expect(find.text('Add a choice'), findsOneWidget);

    // The ninth row opens above Add a choice, which moves down with it
    // over the motion's length.
    await tester.ensureVisible(find.text('Add a choice'));
    await tester.pumpAndSettle();
    double addBelowQuestion() =>
        tester.getTopLeft(find.text('Add a choice')).dy -
        tester.getTopLeft(pollFields.at(0)).dy;
    final before = addBelowQuestion();
    await tester.tap(find.text('Add a choice'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    final partWay = addBelowQuestion();
    expect(partWay, greaterThan(before));
    await tester.pumpAndSettle();
    expect(addBelowQuestion(), greaterThan(partWay));
    expect(pollFields, findsNWidgets(10));
    // The sheet keeps to its last row: the new choice shows.
    expect(
      tester.getRect(pollFields.at(9)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(AppSheetPanel)).bottom),
    );

    await tester.enterText(pollFields.at(9), twelvePies[8]);
    for (var i = 9; i < 12; i++) {
      await tester.ensureVisible(find.text('Add a choice'));
      await tester.tap(find.text('Add a choice'));
      await tester.pumpAndSettle();
      await tester.enterText(pollFields.at(i + 1), twelvePies[i]);
    }
    await tester.pump();
    expect(pollFields, findsNWidgets(13));
    expect(find.text('Add a choice'), findsNothing);

    await sendPoll(tester);
    expect(world.chatPolls.starts.single.choices, twelvePies);
  });

  testWidgets('with twelve choices New poll\'s title and Send poll stay put '
      'while the choices scroll between them (V2PollAskTwelve)', (
    tester,
  ) async {
    final world = pollWorld();
    world.groupLimits.limits = fakePlusGroupLimits;
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openNewPoll(tester);
    await fillPoll(tester, whichPie, twelvePies);
    await tester.pumpAndSettle();

    final sheet = find.byType(ChatPollSheet);
    final title = find.descendant(
      of: find.byType(AppSheetPanel),
      matching: find.text('New poll'),
    );
    final send = find.descendant(of: sheet, matching: find.byType(AppButton));
    final titleAt = tester.getRect(title);
    final sendAt = tester.getRect(send);
    final peachAt = tester.getTopLeft(find.text('Peach')).dy;
    // Both are in view with all twelve written, Send poll under them.
    final panel = tester.getRect(find.byType(AppSheetPanel));
    expect(panel.contains(titleAt.center), isTrue);
    expect(panel.contains(sendAt.center), isTrue);
    expect(sendAt.top, greaterThan(tester.getRect(find.text('Rhubarb')).top));

    await tester.drag(find.text('Peach'), const Offset(0, AppSizes.rowMin * 3));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Peach')).dy, greaterThan(peachAt));
    expect(tester.getRect(title), titleAt);
    expect(tester.getRect(send), sendAt);
    expect(find.byType(ChatPollSheet), findsOneWidget);
  });

  testWidgets('at the largest text on a small phone with the keyboard up, '
      'Send poll gives way and scrolls with the choices, and comes back '
      'under them when the keyboard goes', (tester) async {
    final world = pollWorld();
    world.groupLimits.limits = fakePlusGroupLimits;
    final eventId = world.friendsgiving();
    await world.open(
      tester,
      eventId,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await openNewPoll(tester);
    await fillPoll(tester, whichPie, twelvePies.take(3).toList());
    await tester.pumpAndSettle();

    final sheet = find.byType(ChatPollSheet);
    final send = find.descendant(of: sheet, matching: find.byType(AppButton));
    // Whether Send poll is one of what scrolls.
    bool flows() => find
        .ancestor(of: send, matching: find.byType(SingleChildScrollView))
        .evaluate()
        .isNotEmpty;
    expect(flows(), isFalse);

    // The keyboard takes most of a small phone.
    tester.view.viewInsets = FakeViewPadding(
      bottom: smallestPhone.size.height / 2,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(flows(), isTrue);
    expect(
      tester.widget<EditableText>(pollFields.at(0)).controller.text,
      whichPie,
    );

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(flows(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a crew chat\'s New poll goes by its own group', (tester) async {
    final world = pollWorld();
    world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    await openNewPoll(tester);

    await fillPoll(tester, whichPie, twelvePies.take(7).toList());

    expect(pollFields, findsNWidgets(8));
    expect(find.text('Add a choice'), findsOneWidget);
  });

  testWidgets('when the group gets Rounds+ with the sheet up, Add a choice '
      'comes back; when it ends, it goes again (Done when 5)', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openNewPoll(tester);
    await fillPoll(tester, whichPie, twelvePies.take(6).toList());
    expect(find.text('Add a choice'), findsNothing);

    world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(find.text('Add a choice'), findsOneWidget);

    world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
    await tester.pumpAndSettle();
    expect(find.text('Add a choice'), findsNothing);
    // What was typed stays.
    expect(pollFields, findsNWidgets(7));
  });

  testWidgets('a poll of six choices shows them all, as today', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 6);
    await world.open(tester, eventId);

    expect(find.byType(ChatPollMore), findsNothing);
    expect(find.byType(FoldLine), findsNothing);
    expect(inChat(find.byType(ChatCardChoice)), findsNWidgets(6));
  });

  testWidgets('a poll of twelve shows its first six in the order written '
      'and "and 6 more choices", which opens the rest in place; Show '
      'fewer folds them away', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 12);
    await world.open(tester, eventId);

    expect(inChat(find.text('and 6 more choices')), findsOneWidget);
    expect(restHeight(tester), 0);
    // Folded, the rest can't be heard or tapped.
    expect(find.bySemanticsLabel(RegExp('^Blueberry')), findsNothing);
    final sixth = tester.getRect(pollChoice(twelvePies[5]));
    final line = tester.getRect(find.byType(FoldLine));
    expect(line.top, greaterThan(sixth.bottom));
    for (var i = 1; i < 6; i++) {
      expect(
        tester.getTopLeft(pollChoice(twelvePies[i])).dy,
        greaterThan(tester.getTopLeft(pollChoice(twelvePies[i - 1])).dy),
      );
    }

    // The thread is on its newest, so it stays there: the card's last
    // line keeps its place and the card grows up, as any row does.
    final voted = tester.getRect(inChat(find.textContaining('voted')));
    await tester.tap(find.text('and 6 more choices'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    // Part way: the rest has some of its room.
    final partWay = restHeight(tester);
    expect(partWay, greaterThan(0));
    await tester.pumpAndSettle();
    expect(restHeight(tester), greaterThan(partWay));
    expect(inChat(find.text('Show fewer')), findsOneWidget);
    expect(inChat(find.text('and 6 more choices')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Blueberry')), findsOneWidget);
    expect(tester.getRect(inChat(find.textContaining('voted'))), voted);
    // Each of the rest follows the one before, the same gap apart.
    final gap =
        tester.getRect(pollChoice('Pecan')).top -
        tester.getRect(pollChoice('Pumpkin')).bottom;
    for (var i = 6; i < 12; i++) {
      expect(
        tester.getRect(pollChoice(twelvePies[i])).top -
            tester.getRect(pollChoice(twelvePies[i - 1])).bottom,
        gap,
      );
    }

    // A vote on one of the rest lands as any vote does.
    await tapPollChoice(tester, 'Rhubarb');
    expect(pollChoiceNow(tester, 'Rhubarb').picked, isTrue);

    await tester.ensureVisible(find.text('Show fewer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(restHeight(tester), 0);
    expect(inChat(find.text('and 6 more choices')), findsOneWidget);
  });

  testWidgets('further up the thread, the question stays where it is and '
      'the card opens downward', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 12);
    for (var i = 0; i < 14; i++) {
      world.say(eventId, jordan, 'Pie talk $i', central(11, 28, 12, i));
    }
    await world.open(tester, eventId);
    await tester.dragUntilVisible(
      find.text('and 6 more choices'),
      find.byType(ChatThreadView),
      const Offset(0, 150),
    );
    await tester.pumpAndSettle();
    final question = tester.getTopLeft(inChat(find.text(whichPie)));

    await tester.tap(find.text('and 6 more choices'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getTopLeft(inChat(find.text(whichPie))), question);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(inChat(find.text(whichPie))), question);
    expect(restHeight(tester), greaterThan(0));

    await tester.ensureVisible(find.text('Show fewer'));
    await tester.pumpAndSettle();
    final again = tester.getTopLeft(inChat(find.text(whichPie)));
    await tester.tap(find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(inChat(find.text(whichPie))), again);
  });

  testWidgets('seven choices fold to "and 1 more choice"', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 7);
    await world.open(tester, eventId);

    expect(inChat(find.text('and 1 more choice')), findsOneWidget);
  });

  testWidgets('with Reduce Motion on the rest takes its room at once and '
      'fades in', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 12);
    await world.open(tester, eventId);

    await tester.tap(find.text('and 6 more choices'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 20));
    final atOnce = restHeight(tester);
    expect(atOnce, greaterThan(0));
    await tester.pumpAndSettle();
    expect(restHeight(tester), atOnce);
  });

  testWidgets('at the largest text on a small phone a poll of twelve, '
      'open, cuts nothing off', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    askManyPies(world, ChatRoom.event(eventId), 12);
    await world.open(
      tester,
      eventId,
      phone: smallestPhone,
      textScale: largestTextScale,
    );

    await tester.ensureVisible(find.byType(FoldLine));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FoldLine));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(inChat(find.text('Show fewer')), findsOneWidget);
  });
}
