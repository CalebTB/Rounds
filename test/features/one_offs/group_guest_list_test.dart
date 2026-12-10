// A group event with guests (Sprint 17; V2EventGuests, V2GuestList): Who's
// coming counts the guests, "4 going, 2 of them guests · 1 maybe · 1 no
// reply"; the guest list keeps members and guests apart, says who answered
// by link, and that guests see nothing else from the group. Its host also
// gets the link card and removes a guest with a tap.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/event_person.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  EventPerson web(String name, RsvpResponse answer) => EventPerson(
    kind: EventPersonKind.guest,
    guestId: 'guest-$name',
    displayName: name,
    isHost: false,
    answer: answer,
    answeredByLink: true,
  );

  /// Friendsgiving in The Usuals with guests, hosted by [host]: Sam and
  /// Jordan going, Priya with no reply; Robin and Kai going from the link
  /// and Tess maybe.
  Future<(OneOffWorld, String)> friendsgiving(
    WidgetTester tester, {
    required String host,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = OneOffWorld();
    final id = world.events.addEvent(
      groupId: world.usuals,
      creatorId: host,
      title: 'Friendsgiving',
      start: StartsAt(testToday.add(const Duration(days: 2))),
      guestsOn: true,
    );
    world.events
      ..putAnswer(id, sam.id, RsvpResponse.going)
      ..putAnswer(id, jordan.id, RsvpResponse.going);
    world.oneOffs.people[id] = [
      EventPerson(
        kind: EventPersonKind.member,
        userId: host,
        displayName: host == sam.id ? 'Sam' : 'Jordan',
        isHost: true,
        answer: RsvpResponse.going,
      ),
      web('Robin', RsvpResponse.going),
      web('Kai', RsvpResponse.going),
      web('Tess', RsvpResponse.maybe),
    ];
    await world.pump(tester, phone: phone, textScale: textScale);
    routerOf(tester).go(AppRoutes.eventOn(AppRoutes.events, id));
    await tester.pumpAndSettle();
    return (world, id);
  }

  final counts = strings.guestsOnCounts(4, 2, 1, 1);

  testWidgets('Who\'s coming counts the guests', (tester) async {
    await friendsgiving(tester, host: jordan.id);
    expect(find.text(counts), findsOneWidget);
  });

  testWidgets('the list keeps members and guests apart', (tester) async {
    await friendsgiving(tester, host: jordan.id);
    await tester.tap(find.text(strings.eventSeeAll));
    await tester.pumpAndSettle();
    expect(find.text(counts), findsOneWidget);
    expect(
      find.text(strings.guestsGoingFromSection('The Usuals', 2).toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.text(strings.guestsLinkSection(2).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(strings.guestsAnsweredByLink), findsNWidgets(3));
    await tester.ensureVisible(
      find.text(strings.guestsOnlyThisEvent('The Usuals')),
    );
    expect(
      find.text(strings.guestsOnlyThisEvent('The Usuals')),
      findsOneWidget,
    );
    // A member sees no link and removes nobody.
    expect(find.text(strings.guestLinkLabel), findsNothing);
    await tester.tap(find.text('Robin'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestRemoveTitle('Robin')), findsNothing);
  });

  testWidgets('its host gets the link and removes a guest, not a member', (
    tester,
  ) async {
    final (world, _) = await friendsgiving(tester, host: sam.id);
    await tester.tap(find.text(strings.eventSeeAll));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestLinkLabel), findsOneWidget);
    await tester.ensureVisible(find.text('Jordan'));
    await tester.tap(find.text('Jordan'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestRemoveTitle('Jordan')), findsNothing);
    await tester.ensureVisible(find.text('Robin'));
    await tester.tap(find.text('Robin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.guestRemoveConfirm('Robin')));
    await tester.pumpAndSettle();
    expect(world.oneOffs.removed, ['guest-Robin']);
  });

  testWidgets('the list holds on the smallest phone at the largest text', (
    tester,
  ) async {
    await friendsgiving(
      tester,
      host: sam.id,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await tester.ensureVisible(find.text(strings.eventSeeAll));
    await tester.tap(find.text(strings.eventSeeAll));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
