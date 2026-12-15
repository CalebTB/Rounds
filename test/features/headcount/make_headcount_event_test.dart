// Make it an event (Chat piece 2, Part D; Builds 13 and 14, Done when 9
// and 10): the New event form filled in from the headcount with its Going
// banner; sending calls headcount_to_event, marks the In people Going and
// closes the headcount; the form closes back to the crew chat with the
// toast, the grey line and the event's card, the headcount folded away;
// the card grows into the event over the crew chat, with no tab bar, what
// the page opens opens there too, and Back shrinks it into the crew chat
// as it was left; a cancelled one shows as cancelled; and a
// second press after another phone made it reads "already an event".
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/guests_screen.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/chat_cards/event_live_card.dart';
import 'package:rounds/features/chat_cards/gone_live_card.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/headcount/headcount.dart';

import '../../support/router_path.dart';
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

/// The back button on [screen]'s top bar.
Finder backOn(Type screen) =>
    find.descendant(of: find.byType(screen), matching: find.byType(TopBarBack));

/// No words on screen in Flutter's underlined fallback style.
void expectNoUnderlines() {
  for (final text in find.byType(Text).evaluate()) {
    expect(
      DefaultTextStyle.of(text).style.decoration,
      isNot(TextDecoration.underline),
    );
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
    // The chat's one event card (Chat piece 5, Builds 5).
    expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
    expect(inChat(find.text('You made an event')), findsOneWidget);
    // The headcount folded away in the event card's place.
    expect(inChat(find.text('Make it an event')), findsNothing);
    expect(inChat(find.byType(ChatCardChoice)), findsNothing);
  });

  testWidgets('tapping the event card grows it into the event over the '
      'crew chat, with no tab bar (Motion 14, as on Home); what the page '
      'opens opens over the chat too, and Back shrinks it into the crew '
      'chat as it was left', (tester) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);
    await send(tester);
    // The toast, over the card's middle, goes first.
    await tester.pumpAndSettle();
    // A message half typed, still there after the event (Caleb, Dec 15).
    await type(tester, 'Bringing chairs');

    // Part way, the card grows over the chat, its words in the app's style
    // (no fallback underlines).
    await tester.ensureVisible(inChat(find.text('Open')));
    await tester.pumpAndSettle();
    await tester.tap(inChat(find.text('Open')));
    await tester.pump();
    await tester.pump(AppDurations.durationFast);
    expectNoUnderlines();
    await tester.pumpAndSettle();

    // The event page, over the crew chat: no tab bar, the chat kept under
    // it, its words in the app's style, and its back naming the crew chat.
    expect(find.byType(EventScreen), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(find.byType(ChatScreen, skipOffstage: false), findsOneWidget);
    expectNoUnderlines();
    expect(
      find.descendant(
        of: backOn(EventScreen),
        matching: find.text('Crew chat'),
      ),
      findsOneWidget,
    );

    // What the page opens opens over the crew chat too, and works there
    // (See all crashed the router, Caleb's simulator test, Dec 14); its
    // back returns to the event page.
    await tester.ensureVisible(find.text('See all').first);
    await tester.tap(find.text('See all').first);
    await tester.pumpAndSettle();
    expect(find.byType(GuestsScreen), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(
      routerPath(tester),
      AppRoutes.guestsOn(
        AppRoutes.crewChatOn(AppRoutes.home, world.groupId),
        world.headcounts.toEvents.single.eventId,
      ),
    );
    expectNoUnderlines();
    await tester.tap(backOn(GuestsScreen));
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);

    // Back shrinks the page into its card, in the crew chat as it was
    // left, the half-typed message still there.
    await tester.tap(backOn(EventScreen));
    await tester.pump();
    await tester.pump(AppDurations.durationFast);
    expectNoUnderlines();
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsNothing);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(
      routerPath(tester),
      AppRoutes.crewChatOn(AppRoutes.home, world.groupId),
    );
    expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
    expect(inChat(find.text('Bringing chairs')), findsOneWidget);
    expectNoUnderlines();
  });

  testWidgets('an event page at its crew chat path opens over the crew '
      'chat, its back naming it, and goes back down to it', (tester) async {
    final world = twoIn();
    await openHeadcountChat(tester, world);
    await openForm(tester);
    await send(tester);
    await tester.pumpAndSettle();

    // The kit opens the crew chat over Home, as a crew push does.
    final chat = AppRoutes.crewChatOn(AppRoutes.home, world.groupId);
    final router = GoRouter.of(tester.element(find.byType(ChatScreen)));
    final eventId = world.headcounts.toEvents.single.eventId;
    unawaited(router.push(AppRoutes.eventOn(chat, eventId)));
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expectNoUnderlines();
    await tester.tap(
      find.descendant(
        of: backOn(EventScreen),
        matching: find.text('Crew chat'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsNothing);
    expect(routerPath(tester), chat);
    expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
  });

  testWidgets('a cancelled event dims its card, struck through with '
      'nothing to answer, the headcount it was made from folded away '
      '(Chat piece 5, Builds 6)', (tester) async {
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

    expect(inChat(find.byType(GoneLiveCard)), findsOneWidget);
    expect(inChat(find.text('Riley made an event')), findsOneWidget);
    expect(
      inChat(find.text('Cancelled. Nothing to answer any more.')),
      findsOneWidget,
    );
    expect(inChat(find.text('Going')), findsNothing);
    expect(inChat(find.text('Make it an event')), findsNothing);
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
