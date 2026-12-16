// The headcount card in the crew chat (Chat piece 2, Part D; Builds 12
// and 15, Done when 8): who asked, the question and day, In, Maybe and
// Out with their faces and counts, "N of M answered", your answer filled
// plum; answering, changing and taking back; a friend's answer landing
// live; offline; closed; and the hold menu's Close.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/headcount/headcount.dart';
import 'package:rounds/features/headcount/headcount_failure.dart';

import '../chat/chat_test_kit.dart';
import 'headcount_kit.dart';

void main() {
  testWidgets('the card shows who asked, the question, the day, the rows '
      'and how many of the group answered', (tester) async {
    final world = headcountWorld()
      ..askLakeDay(
        answered: {
          riley: HeadcountAnswer.yes,
          jordan: HeadcountAnswer.yes,
          sam: HeadcountAnswer.maybe,
          alex: HeadcountAnswer.no,
        },
      );
    await openHeadcountChat(tester, world);

    expect(
      inChat(find.text('Riley asked · 11:43 AM', findRichText: true)),
      findsOneWidget,
    );
    expect(inChat(find.text(lakeDay)), findsOneWidget);
    expect(inChat(find.text('Sat, Dec 19')), findsOneWidget);
    expect(choiceNow(tester, 'In').count, 2);
    expect(choiceNow(tester, 'Maybe').count, 1);
    expect(choiceNow(tester, 'Out').count, 1);
    // The bars are each row's share of the seven in the group.
    expect(choiceNow(tester, 'In').share, closeTo(2 / 7, 0.001));
    expect(inChat(find.text('4 of 7 answered')), findsOneWidget);
    expect(inChat(find.bySemanticsLabel('In, 2')), findsOneWidget);
  });

  testWidgets('tapping a row answers, another changes it, and yours takes '
      'it back (Done when 8)', (tester) async {
    final world = headcountWorld()..askLakeDay();
    await openHeadcountChat(tester, world);

    await tapChoice(tester, 'In');
    expect(choiceNow(tester, 'In').picked, isTrue);
    expect(choiceNow(tester, 'In').count, 1);
    expect(inChat(find.bySemanticsLabel('In, 1, your answer')), findsOneWidget);

    await tapChoice(tester, 'Maybe');
    expect(choiceNow(tester, 'In').picked, isFalse);
    expect(choiceNow(tester, 'In').count, 0);
    expect(choiceNow(tester, 'Maybe').picked, isTrue);

    await tapChoice(tester, 'Maybe');
    expect(choiceNow(tester, 'Maybe').picked, isFalse);
    expect(choiceNow(tester, 'Maybe').count, 0);
    expect(world.headcounts.answers.map((a) => a.answer), [
      HeadcountAnswer.yes,
      HeadcountAnswer.maybe,
      null,
    ]);
    expect(world.headcounts.headcountWith('h1')!.answers, isEmpty);
  });

  testWidgets('a friend\'s answer lands live: the count, the face and the '
      'line change without a pull (Done when 8)', (tester) async {
    final world = headcountWorld()..askLakeDay();
    await openHeadcountChat(tester, world);
    expect(choiceNow(tester, 'In').count, 0);

    world.headcounts.answerAs('h1', jordan.id, HeadcountAnswer.yes);
    await tester.pumpAndSettle();

    expect(choiceNow(tester, 'In').count, 1);
    expect(choiceNow(tester, 'In').faces.single.id, jordan.id);
    expect(inChat(find.text('1 of 7 answered')), findsOneWidget);
    expect(world.headcounts.listening, [world.groupId]);
  });

  testWidgets('an answer that didn\'t go through goes back, and says so '
      'with Retry', (tester) async {
    final world = headcountWorld()..askLakeDay();
    await openHeadcountChat(tester, world);
    world.headcounts.failure = const HeadcountFailure(
      HeadcountProblem.unreachable,
    );

    await tapChoice(tester, 'In');

    expect(choiceNow(tester, 'In').picked, isFalse);
    expect(find.text('Couldn’t save your answer.'), findsOneWidget);
    world.headcounts.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(choiceNow(tester, 'In').picked, isTrue);
  });

  testWidgets('offline the rows are dimmed and take no answer', (tester) async {
    final world = headcountWorld()..askLakeDay();
    await openHeadcountChat(tester, world);
    world.online.online = false;
    await tester.pumpAndSettle();

    expect(choiceNow(tester, 'In').enabled, isFalse);
    await tester.tap(choice('In'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(world.headcounts.answers, isEmpty);
  });

  testWidgets('Make it an event is dimmed with its line until someone is '
      'In, then anyone in the group can press it', (tester) async {
    final world = headcountWorld()
      ..askLakeDay(answered: {sam: HeadcountAnswer.maybe});
    await openHeadcountChat(tester, world);

    expect(
      inChat(find.text('Once someone says In, anyone can make it an event.')),
      findsOneWidget,
    );
    expect(makeEventButton(tester).onPressed, isNull);

    world.headcounts.answerAs('h1', jordan.id, HeadcountAnswer.yes);
    await tester.pumpAndSettle();

    expect(
      inChat(find.text('Anyone in The Usuals can do this.')),
      findsOneWidget,
    );
    expect(makeEventButton(tester).onPressed, isNotNull);
  });

  testWidgets('a closed headcount reads Closed and takes no answers', (
    tester,
  ) async {
    final world = headcountWorld()
      ..askLakeDay(
        answered: {jordan: HeadcountAnswer.yes},
        closedAt: central(11, 28, 11, 50),
      );
    await openHeadcountChat(tester, world);

    expect(inChat(find.text('Closed')), findsOneWidget);
    expect(inChat(find.text('Make it an event')), findsNothing);
    expect(choiceNow(tester, 'In').onTap, isNull);
  });

  testWidgets('a headcount made a circle\'s event, with no card in the '
      'chat, reads Closed', (tester) async {
    final world = headcountWorld()
      ..askLakeDay(answered: {jordan: HeadcountAnswer.yes}, eventId: 'e9');
    await openHeadcountChat(tester, world);

    expect(inChat(find.text(lakeDay)), findsOneWidget);
    expect(inChat(find.text('Closed')), findsOneWidget);
  });

  testWidgets('holding it as whoever asked: reactions, Reply, Close and '
      'Delete, no Copy; Close closes it', (tester) async {
    final world = headcountWorld()..askLakeDay(asker: casey);
    await openHeadcountChat(tester, world);

    await tester.longPress(inChat(find.text(lakeDay)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Reply'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete'), findsOneWidget);
    expect(find.bySemanticsLabel('Copy'), findsNothing);
    expect(find.bySemanticsLabel('Report'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(world.headcounts.closes, ['h1']);
    expect(inChat(find.text('Closed')), findsOneWidget);
    expect(choiceNow(tester, 'In').onTap, isNull);

    // Closed, the hold menu no longer offers Close.
    await tester.longPress(inChat(find.text(lakeDay)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Close'), findsNothing);
  });

  testWidgets('holding a friend\'s headcount offers Report, not Close or '
      'Delete', (tester) async {
    final world = headcountWorld()..askLakeDay();
    await openHeadcountChat(tester, world);

    await tester.longPress(inChat(find.text(lakeDay)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Reply'), findsOneWidget);
    expect(find.bySemanticsLabel('Report'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    expect(find.bySemanticsLabel('Delete'), findsNothing);
    expect(find.bySemanticsLabel('Copy'), findsNothing);
  });
}

/// Make it an event on the card.
AppButton makeEventButton(WidgetTester tester) => tester.widget<AppButton>(
  inChat(
    find.byWidgetPredicate(
      (widget) => widget is AppButton && widget.label == 'Make it an event',
    ),
  ),
);
