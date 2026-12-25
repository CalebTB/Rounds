// Make it a round (Sprint 17; V2OneOffOver, V2RoundSheet, V2RoundGroup,
// Motion 28): a finished one-off's host gets Make it a round in place of
// Do it again; its sheet offers a group with those who came, and no
// tradition yet; New group lists who's in, Start the group makes it, the
// app is in it, and the web guests are sent its invite link.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/crew/invite_code_text.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  late String madeGroup;

  String whereNow(WidgetTester tester) => routerOfApp(
    tester,
  ).routerDelegate.currentConfiguration.last.matchedLocation;

  /// Inside Game night, which is over: Sam hosted, Priya came with an
  /// account, Kai from the web, and Tess said maybe.
  Future<OneOffWorld> gameNight(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = world.gameNight;
    world.oneOffs.people[world.gameNight] = [
      EventPerson(
        kind: EventPersonKind.member,
        userId: sam.id,
        displayName: 'Sam',
        isHost: true,
        answer: RsvpResponse.going,
      ),
      EventPerson(
        kind: EventPersonKind.guest,
        userId: priya.id,
        guestId: 'guest-priya',
        displayName: 'Priya',
        isHost: false,
        answer: RsvpResponse.going,
      ),
      const EventPerson(
        kind: EventPersonKind.guest,
        guestId: 'guest-kai',
        displayName: 'Kai',
        isHost: false,
        answer: RsvpResponse.going,
        answeredByLink: true,
      ),
      const EventPerson(
        kind: EventPersonKind.guest,
        guestId: 'guest-tess',
        displayName: 'Tess',
        isHost: false,
        answer: RsvpResponse.maybe,
        answeredByLink: true,
      ),
    ];
    world.oneOffs.makeGroup = (eventId, name) => madeGroup = world.crew
        .addGroup(name: name, members: [sam.id, priya.id]);
    await world.pump(tester, phone: phone, textScale: textScale);
    return world;
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.text(strings.pastEventMakeRound));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.pastEventMakeRound));
    await tester.pumpAndSettle();
  }

  testWidgets('the host gets Make it a round in place of Do it again', (
    tester,
  ) async {
    await gameNight(tester);
    expect(find.text(strings.pastEventMakeRound), findsOneWidget);
    expect(find.text(strings.pastEventDoItAgain), findsNothing);
  });

  testWidgets('its guests get neither Make it a round nor Do it again', (
    tester,
  ) async {
    final world = OneOffWorld();
    final quiz = world.events.addEvent(
      groupId: null,
      creatorId: jordan.id,
      title: 'Pub quiz',
      start: StartsAt(testToday.subtract(const Duration(days: 3))),
    );
    world.events.oneOffGuests[quiz] = {sam.id};
    world.oneOffs.oneOffs[sam.id] = [
      ...world.oneOffs.oneOffs[sam.id]!,
      OneOff(
        eventId: quiz,
        title: 'Pub quiz',
        startsAt: testToday.subtract(const Duration(days: 3)).toUtc(),
        endsAt: testToday.subtract(const Duration(days: 2)).toUtc(),
        timeZone: 'UTC',
        muted: false,
        isHost: false,
        hostName: 'Jordan',
      ),
    ];
    world.oneOffs.people[quiz] = [
      EventPerson(
        kind: EventPersonKind.member,
        userId: jordan.id,
        displayName: 'Jordan',
        isHost: true,
        answer: RsvpResponse.going,
      ),
      EventPerson(
        kind: EventPersonKind.guest,
        userId: sam.id,
        guestId: 'guest-sam',
        displayName: 'Sam',
        isHost: false,
        answer: RsvpResponse.going,
      ),
    ];
    world.lastGroup.oneOffs[sam.id] = quiz;
    await world.pump(tester);
    expect(find.text('Pub quiz'), findsWidgets);
    expect(find.byType(PastEventPage), findsOneWidget);
    expect(find.text(strings.pastEventMakeRound), findsNothing);
    expect(find.text(strings.pastEventDoItAgain), findsNothing);
  });

  testWidgets('the sheet offers a group with those who came, and no '
      'tradition', (tester) async {
    await gameNight(tester);
    await openSheet(tester);
    expect(find.text(strings.roundSheetTitle), findsWidgets);
    expect(
      find.text(strings.roundSheetSubtitle('Game night at mine', 3)),
      findsOneWidget,
    );
    expect(find.text(strings.roundSheetGroup(3)), findsOneWidget);
    expect(find.textContaining('tradition'), findsNothing);
  });

  testWidgets('New group lists who\'s in, and Start the group makes it, '
      'goes into it and shares its invite link', (tester) async {
    final world = await gameNight(tester);
    await openSheet(tester);
    await tester.tap(find.text(strings.roundSheetGroup(3)));
    await tester.pumpAndSettle();
    expect(whereNow(tester), AppRoutes.makeRound(world.gameNight));
    expect(find.text(strings.roundGroupTitle), findsOneWidget);
    expect(
      find.text(strings.roundGroupWhosIn(3).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(strings.roundGroupOwner), findsOneWidget);
    expect(find.text(strings.roundGroupHasRounds), findsOneWidget);
    expect(find.text(strings.roundGroupGetsLink), findsOneWidget);
    expect(find.text('Tess'), findsNothing);

    await tester.enterText(find.byType(EditableText), 'Game night crew');
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.roundGroupStart));
    await tester.pumpAndSettle();

    expect(world.oneOffs.rounds, [
      (eventId: world.gameNight, groupName: 'Game night crew'),
    ]);
    expect(
      find.text(strings.roundGroupMembers(3).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(strings.roundGroupMember), findsOneWidget);
    expect(find.text(strings.roundGroupInviteSent), findsOneWidget);
    expect(world.share.shared, hasLength(1));
    final code = (await world.crew.invite(madeGroup)).code;
    expect(
      world.share.shared.single,
      strings.inviteShareMessage(
        'Game night crew',
        AppConfig.appName,
        InviteLinks.build(code).toString(),
        InviteCodeText.shown(code),
      ),
    );

    await tester.tap(find.text(strings.roundGroupOpen('Game night crew')));
    await tester.pumpAndSettle();
    expect(whereNow(tester), AppRoutes.home);
  });

  testWidgets('New group\'s words are the app\'s own, with no underline', (
    tester,
  ) async {
    final world = await gameNight(tester);
    routerOfApp(tester).push(AppRoutes.makeRound(world.gameNight));
    await tester.pumpAndSettle();
    final style = DefaultTextStyle.of(
      tester.element(find.text(strings.roundGroupOwner)),
    ).style;
    expect(style.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('New group holds on the smallest phone at the largest text', (
    tester,
  ) async {
    final world = await gameNight(
      tester,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    routerOfApp(tester).push(AppRoutes.makeRound(world.gameNight));
    await tester.pumpAndSettle();
    expect(find.text(strings.roundGroupStart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
