// The + beside the message box and Ask who's free (Chat piece 2, Part D;
// Builds 10 and 11, Done when 8): the crew chat's + opens the Add menu
// with Ask who's free and Poll (and from Dec 16 Make an event and Start a
// date poll above them, crew_plus_test.dart), and an event chat's offers
// no Ask who's free (Part E's tests cover its Poll); the
// sheet asks with a question and an optional day on the phone's own date
// picker, and the card arrives in the thread. The empty crew chat's
// button opens the same sheet.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_add_button.dart';
import 'package:rounds/features/headcount/ask_headcount_sheet.dart';
import 'package:rounds/features/headcount/headcount_failure.dart';

import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'headcount_kit.dart';

Finder get addButton => inChat(find.byType(ChatAddButton));

/// Opens the + menu.
Future<void> openAddMenu(WidgetTester tester) async {
  await tester.tap(addButton);
  await tester.pumpAndSettle();
}

/// Ask who's free in the open menu.
Finder get askItem => find.bySemanticsLabel('Ask who’s free');

/// The sheet's Ask.
AppButton askButton(WidgetTester tester) => tester.widget<AppButton>(
  find.descendant(
    of: find.byType(AskHeadcountSheet),
    matching: find.byType(AppButton),
  ),
);

const unreachable = HeadcountFailure(HeadcountProblem.unreachable);

Finder get questionField => find.descendant(
  of: find.byType(AskHeadcountSheet),
  matching: find.byType(EditableText),
);

void main() {
  testWidgets('the crew chat has the +, and it opens the Add menu with Poll '
      'and Ask who\'s free; its X closes it', (tester) async {
    final world = headcountWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);

    expect(inChat(find.bySemanticsLabel('Add')), findsOneWidget);
    await openAddMenu(tester);

    expect(askItem, findsOneWidget);
    expect(find.text('In, Maybe or Out'), findsOneWidget);
    expect(find.text('Poll'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);

    await tester.tap(addButton);
    await tester.pumpAndSettle();
    expect(askItem, findsNothing);
  });

  testWidgets('an event chat\'s + offers no Ask who\'s free (Not yet)', (
    tester,
  ) async {
    final world = headcountWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openAddMenu(tester);

    expect(askItem, findsNothing);
  });

  testWidgets('offline the + is dimmed and opens nothing', (tester) async {
    final world = headcountWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    world.online.online = false;
    await tester.pumpAndSettle();

    expect(tester.widget<ChatAddButton>(addButton).enabled, isFalse);
    await tester.tap(addButton, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(askItem, findsNothing);
  });

  testWidgets('Ask who\'s free asks with the question, and the card lands '
      'in the thread (Done when 8)', (tester) async {
    final world = headcountWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    await openAddMenu(tester);
    await tester.tap(askItem);
    await tester.pumpAndSettle();

    expect(find.byType(AskHeadcountSheet), findsOneWidget);
    expect(
      find.text('Everyone in The Usuals can answer In, Maybe or Out.'),
      findsOneWidget,
    );
    expect(find.text('Add a day'), findsOneWidget);
    expect(askButton(tester).onPressed, isNull);

    await tester.enterText(questionField, ' $lakeDay ');
    await tester.pump();
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(find.byType(AskHeadcountSheet), findsNothing);
    expect(world.headcounts.asks.single.question, lakeDay);
    expect(world.headcounts.asks.single.day, isNull);
    expect(inChat(find.text(lakeDay)), findsOneWidget);
    expect(
      inChat(find.text('You asked · 12 PM', findRichText: true)),
      findsOneWidget,
    );
    expect(inChat(find.text('0 of 7 answered')), findsOneWidget);
  });

  testWidgets('the day is picked on the phone\'s own date picker, and can be '
      'cleared', (tester) async {
    final world = headcountWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    await openAddMenu(tester);
    await tester.tap(askItem);
    await tester.pumpAndSettle();
    await tester.enterText(questionField, lakeDay);

    await tester.tap(find.text('Add a day'));
    await tester.pumpAndSettle();
    // Android's own picker, opening on today: OK keeps it.
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Sat, Nov 28'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Clear the day'));
    await tester.pumpAndSettle();
    expect(find.text('Add a day'), findsOneWidget);

    await tester.tap(find.text('Add a day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(world.headcounts.asks.single.day, isNotNull);
    expect(world.headcounts.asks.single.day!.isoDate, '2026-11-28');
  });

  testWidgets('an ask that didn\'t go through says so under the field, and '
      'the sheet stays', (tester) async {
    final world = headcountWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    world.headcounts.failure = unreachable;
    await openAddMenu(tester);
    await tester.tap(askItem);
    await tester.pumpAndSettle();
    await tester.enterText(questionField, lakeDay);
    await tester.pump();
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(find.byType(AskHeadcountSheet), findsOneWidget);
    expect(
      find.text('Couldn’t ask. Check your connection and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('the empty crew chat\'s Ask who\'s free opens the sheet', (
    tester,
  ) async {
    reduceMotion(tester);
    final world = headcountWorld();
    await world.openCrewChat(tester);

    await tester.tap(inChat(find.text('Ask who’s free')));
    await tester.pumpAndSettle();

    expect(find.byType(AskHeadcountSheet), findsOneWidget);
  });
}
