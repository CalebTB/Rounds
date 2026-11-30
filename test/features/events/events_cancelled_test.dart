// A cancelled event on the Events tab and Home (MvpEvents' Trivia night):
// it stays in the list, struck through, with its Cancelled chip and who
// cancelled it, its tile in the Past tone; it is never Up next.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/answer_chip.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../home/home_support.dart';
import 'events_support.dart';

TextDecoration? decorationOf(WidgetTester tester, Finder card, String text) =>
    tester
        .renderObject<RenderParagraph>(
          find.descendant(of: card, matching: find.text(text)),
        )
        .text
        .style
        ?.decoration;

void main() {
  testWidgets('a cancelled event stays on the Events tab, struck through, '
      'with "Cancelled by Sam", the Cancelled chip and a Past tile; the '
      'next one on is the coral one', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan, alex]);
    final trivia = world.add('Trivia night', central(december(8), 19));
    world.add('Pizza night', central(december(10), 19), place: 'Sam’s');
    await world.events.cancelAs(trivia, sam.id);
    await world.openEvents(tester);

    expect(cardTitles(tester), ['Trivia night', 'Pizza night']);
    final card = cardOf('Trivia night');
    expect(
      decorationOf(tester, card, 'Trivia night'),
      TextDecoration.lineThrough,
    );
    expect(
      find.descendant(of: card, matching: find.text('Cancelled by Sam')),
      findsOneWidget,
    );
    final chip = tester.widget<AppChip>(
      find.descendant(of: card, matching: find.byType(AppChip)),
    );
    expect(chip.label, strings.eventChipCancelled);
    expect(chip.tone, AppChipTone.neutral);
    expect(chip.compact, isTrue);
    expect(
      find.descendant(of: card, matching: find.byType(AnswerChip)),
      findsNothing,
    );
    expect(
      tester
          .widget<DateTile>(
            find.descendant(of: card, matching: find.byType(DateTile)),
          )
          .state,
      DateTileState.past,
    );
    expect(
      tester
          .widget<DateTile>(
            find.descendant(
              of: cardOf('Pizza night'),
              matching: find.byType(DateTile),
            ),
          )
          .state,
      DateTileState.upNext,
    );
    expect(
      decorationOf(tester, cardOf('Pizza night'), 'Pizza night'),
      isNot(TextDecoration.lineThrough),
    );
  });

  testWidgets('its host reads "Cancelled by you"', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan]);
    final trivia = world.add('Trivia night', central(december(8), 19));
    await world.events.cancelAs(trivia, sam.id);
    await world.openEvents(tester);
    expect(onEvents('Cancelled by you'), findsOneWidget);
  });

  testWidgets('Home\'s Up next is the soonest event still on', (tester) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    final trivia = world.add('Trivia night', central(december(8), 19));
    world.add('Pizza night', central(december(10), 19));
    await world.events.cancelAs(trivia, sam.id);
    await world.pump(tester);

    final upNext = find.byType(UpNextCard);
    expect(upNext, findsOneWidget);
    expect(
      find.descendant(of: upNext, matching: find.text('Pizza night')),
      findsOneWidget,
    );
    expect(onHome('Trivia night'), findsNothing);
  });

  testWidgets('with every event still to come cancelled, Home says no plans', (
    tester,
  ) async {
    final world = EventsWorld.of(jordan, [sam, jordan]);
    final trivia = world.add('Trivia night', central(december(8), 19));
    await world.events.cancelAs(trivia, sam.id);
    await world.pump(tester);

    expect(find.byType(UpNextCard), findsNothing);
    expect(onHome(strings.eventsEmptyTitle), findsOneWidget);
  });
}
