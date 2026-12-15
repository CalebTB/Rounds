// Make it an event (Chat piece 2, Part D; Builds 13 and 14, Done when 9
// and 10): the New event form filled in from the headcount with its Going
// banner; sending calls headcount_to_event, marks the In people Going and
// closes the headcount; the form closes back to the crew chat with the
// toast, the grey line and the event's card, the headcount folded away;
// the card opens the event, and shows a cancelled one as cancelled; and a
// second press after another phone made it reads "already an event".
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/headcount/headcount.dart';

import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'headcount_kit.dart';

/// Riley's headcount with Riley and Jordan In and Sam Maybe.
ChatWorld twoIn() => headcountWorld()
  ..askLakeDay(
    answered: {
      riley: HeadcountAnswer.yes,
      jordan: HeadcountAnswer.yes,
      sam: HeadcountAnswer.maybe,
    },
  );

Finder get makeEvent => inChat(find.text('Make it an event'));

Future<void> openForm(WidgetTester tester) async {
  await tester.ensureVisible(makeEvent);
  await tester.tap(makeEvent);
  await tester.pumpAndSettle();
}

Finder inForm(Finder finder) =>
    find.descendant(of: find.byType(NewEventScreen), matching: finder);

/// Sends the form and lets it close back to the chat, stopping while the
/// toast is still up (settling would wait it out).
Future<void> send(WidgetTester tester) async {
  await tester.tap(inForm(find.text('Send to The Usuals')));
  for (var step = 0; step < 4; step++) {
    await tester.pump(AppDurations.durationSlow);
  }
}

void main() {
  testWidgets('Make it an event opens New event filled in: the question as '
      'the name, the day, the group and the Going banner (Done when 9)', (
    tester,
  ) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);

    expect(find.byType(NewEventScreen), findsOneWidget);
    final name = tester.widget<EditableText>(
      inForm(find.byType(EditableText)).first,
    );
    expect(name.controller.text, lakeDay);
    expect(inForm(find.text('Sat, Dec 19')), findsOneWidget);
    expect(inForm(find.text('2 people said In.')), findsOneWidget);
    expect(
      inForm(find.text('They’ll be marked Going. The other 5 get the invite.')),
      findsOneWidget,
    );
    expect(inForm(find.text('Send to The Usuals')), findsOneWidget);
  });

  testWidgets('sending makes the event from the headcount: In people Going, '
      'the headcount closed, the form back to the chat with the toast, the '
      'grey line and the event card (Done when 9)', (tester) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);
    await send(tester);

    final made = world.headcounts.toEvents.single;
    expect(made.headcountId, 'h1');
    expect(made.draft.title, lakeDay);
    expect(world.events.created, isEmpty);
    final headcount = world.headcounts.headcountWith('h1')!;
    expect(headcount.isClosed, isTrue);
    expect(headcount.eventId, made.eventId);
    final detail = await world.events.event(made.eventId);
    expect(detail.event.creatorId, casey.id);
    expect(detail.event.start, const StartsOn(dec19));
    expect(detail.answerOf(riley.id), RsvpResponse.going);
    expect(detail.answerOf(jordan.id), RsvpResponse.going);
    expect(detail.answerOf(sam.id), isNull);

    expect(find.byType(NewEventScreen), findsNothing);
    expect(find.text('$lakeDay is made. 2 people are Going.'), findsOneWidget);
    expect(inChat(find.text('You made $lakeDay an event')), findsOneWidget);
    expect(inChat(find.byType(EventCard)), findsOneWidget);
    // The headcount folded away in the event card's place.
    expect(inChat(find.text('Make it an event')), findsNothing);
    expect(inChat(find.byType(ChatCardChoice)), findsNothing);
  });

  testWidgets('tapping the event card opens the event (Motion 14)', (
    tester,
  ) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);
    await send(tester);
    // The toast, over the card's middle, goes first.
    await tester.pumpAndSettle();

    await tester.tap(inChat(find.byType(EventCard)));
    await tester.pumpAndSettle();

    expect(find.byType(EventScreen), findsOneWidget);
    // Over the tab bar, the page brings its own page behind it, so its
    // words are drawn as a tab's page draws them (no Material fallback
    // underlines), and its back names the crew chat.
    expect(
      find.ancestor(
        of: find.byType(EventScreen),
        matching: find.byType(Scaffold),
      ),
      findsWidgets,
    );
    final onPage = find.descendant(
      of: find.byType(EventScreen),
      matching: find.byType(Text),
    );
    final style = DefaultTextStyle.of(tester.element(onPage.first));
    expect(style.style.decoration, isNot(TextDecoration.underline));
    expect(find.text('Crew chat'), findsWidgets);

    // Back shrinks the page into its card (Motion 14): part way, the
    // card's words are drawn in the app's style too, not underlined.
    await tester.tap(find.text('Crew chat').last);
    await tester.pump();
    await tester.pump(AppDurations.durationFast);
    for (final text in find.byType(Text).evaluate()) {
      expect(
        DefaultTextStyle.of(text).style.decoration,
        isNot(TextDecoration.underline),
      );
    }
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsNothing);
    for (final text in find.byType(Text).evaluate()) {
      expect(
        DefaultTextStyle.of(text).style.decoration,
        isNot(TextDecoration.underline),
      );
    }
  });

  testWidgets('a cancelled event shows as cancelled on its card, the '
      'headcount it was made from folded away', (tester) async {
    final world = headcountWorld()
      ..askLakeDay(
        answered: {jordan: HeadcountAnswer.yes},
        eventId: 'lake',
        closedAt: central(11, 28, 11, 50),
      );
    world.events.addEvent(
      id: 'lake',
      groupId: world.groupId,
      creatorId: riley.id,
      title: 'Lake day',
      start: const StartsOn(dec19),
      cancelled: true,
      dayZone: zone,
    );
    world.chat.addMessage(
      ChatMessage(
        id: 'event-card',
        room: world.crewRoom,
        authorId: riley.id,
        kind: ChatMessageKind.event,
        body: '',
        sentAt: central(11, 28, 11, 50),
        card: const ChatEventCard(eventId: 'lake', headcountId: 'h1'),
      ),
    );
    await openHeadcountChat(tester, world);

    expect(inChat(find.byType(EventCard)), findsOneWidget);
    expect(inChat(find.text('Cancelled')), findsOneWidget);
    expect(inChat(find.text(lakeDay)), findsNothing);
  });

  testWidgets('pressed again after another phone made it: no second event, '
      'and the chat says it is already an event (Done when 10)', (
    tester,
  ) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);
    world.headcounts.madeElsewhere('h1', 'their-event');
    await send(tester);

    expect(world.headcounts.toEvents, hasLength(1));
    expect(world.events.created, isEmpty);
    expect(find.byType(NewEventScreen), findsNothing);
    expect(find.text('It’s already an event.'), findsOneWidget);
    expect(inChat(find.text('Closed')), findsOneWidget);
  });
}
