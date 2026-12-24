// Guest links in the app (Sprint 17; V2GuestApp): a link with a guest
// token asks before it joins, then claims the guest row from the web page,
// says "You're in" and opens the event; a bad token says so and goes home; a link with no token opens
// the event when it's yours to see.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/claim/guest_link.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';

import '../../support/app_harness.dart';
import '../../support/fake_incoming_links.dart';
import 'one_off_world.dart';

Uri guestLink(String code, String token) => EventLinks.build(
  code,
).replace(queryParameters: {EventLinks.tokenQuery: token});

String whereNow(WidgetTester tester) => routerOfApp(
  tester,
).routerDelegate.currentConfiguration.last.matchedLocation;

Future<void> toastIn(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(AppDurations.durationFast);
  }
}

void main() {
  /// Sam answered Going on the housewarming's web page, and the link
  /// with Sam's guest token holds that answer.
  OneOffWorld samWasGoing() {
    final world = OneOffWorld();
    world.oneOffs.claimable['ABCD2345:tok-sam'] = world.housewarming;
    world.oneOffs.people[world.housewarming] = [
      for (final person in world.oneOffs.people[world.housewarming]!)
        person.userId == sam.id
            ? EventPerson(
                kind: EventPersonKind.guest,
                userId: sam.id,
                guestId: 'guest-sam',
                displayName: 'Sam',
                isHost: false,
                answer: RsvpResponse.going,
              )
            : person,
    ];
    return world;
  }

  testWidgets('a guest link says you\'re in, with the answer that came '
      'along, and opens the event', (tester) async {
    final world = samWasGoing();
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();

    expect(
      find.text(strings.guestJoinTitle('Maya’s housewarming')),
      findsOneWidget,
    );
    expect(find.text(strings.guestJoinMessage('Jordan')), findsOneWidget);
    expect(world.oneOffs.claims, isEmpty);

    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, ['ABCD2345:tok-sam']);
    expect(find.text(strings.guestClaimTitle('Sam')), findsOneWidget);
    expect(
      find.text(
        strings.guestClaimAnswer(
          strings.guestClaimGoing,
          'Maya’s housewarming',
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text(strings.guestClaimOpen));
    await tester.pumpAndSettle();
    expect(whereNow(tester), AppRoutes.oneOffEvent);
    expect(find.text('Maya’s housewarming'), findsWidgets);
  });

  testWidgets('signed out, the guest link waits through sign-in', (
    tester,
  ) async {
    final world = samWasGoing();
    world.auth.current = null;
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, isEmpty);

    world.auth.emit(sam);
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, isEmpty);
    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, ['ABCD2345:tok-sam']);
    expect(find.text(strings.guestClaimTitle('Sam')), findsOneWidget);
  });

  testWidgets('Not now joins nothing, goes home and forgets the link', (
    tester,
  ) async {
    final world = samWasGoing();
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.guestJoinNotNow));
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, isEmpty);
    expect(whereNow(tester), AppRoutes.home);
    expect(find.text(strings.guestJoinConfirm), findsNothing);
  });

  testWidgets('a second link while the question shows is asked about on its '
      'own, and Join joins that one', (tester) async {
    final world = samWasGoing();
    world.oneOffs.claimable['WXYZ6789:tok-two'] = world.birthday;
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    links.open(guestLink('WXYZ6789', 'tok-two'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestJoinTitle('Sam’s 30th')), findsOneWidget);
    expect(world.oneOffs.claims, isEmpty);
    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(world.oneOffs.claims, ['WXYZ6789:tok-two']);
  });

  testWidgets('a second link opened while the first is read is the one asked '
      'about', (tester) async {
    final world = samWasGoing();
    world.oneOffs.claimable['WXYZ6789:tok-two'] = world.birthday;
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    final reading = world.oneOffs.hold = Completer<void>();
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pump();
    await tester.pump();
    links.open(guestLink('WXYZ6789', 'tok-two'));
    await tester.pump();
    reading.complete();
    world.oneOffs.hold = null;
    await tester.pumpAndSettle();
    expect(find.text(strings.guestJoinTitle('Sam’s 30th')), findsOneWidget);
    expect(world.oneOffs.claims, isEmpty);
  });

  testWidgets('a replaced link has no name to give, and still asks', (
    tester,
  ) async {
    final world = samWasGoing();
    world.oneOffs.guestLinks['ABCD2345:tok-sam'] = const GuestLink(
      status: GuestLinkStatus.ended,
    );
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestJoinTitleNoName), findsOneWidget);
    expect(find.text(strings.guestJoinMessageNoHost), findsOneWidget);
    expect(world.oneOffs.claims, isEmpty);
    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestClaimTitle('Sam')), findsOneWidget);
  });

  testWidgets('a link already claimed has nothing to ask, and opens', (
    tester,
  ) async {
    final world = samWasGoing();
    world.oneOffs.guestLinks['ABCD2345:tok-sam'] = const GuestLink(
      status: GuestLinkStatus.live,
      title: 'Maya’s housewarming',
      hostName: 'Jordan',
    );
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestJoinConfirm), findsNothing);
    expect(find.text(strings.guestClaimOpen), findsOneWidget);
  });

  testWidgets('no connection: Try again reads the link, and still asks', (
    tester,
  ) async {
    final world = samWasGoing();
    world.oneOffs.linkFailure = const OneOffsFailure(
      OneOffsProblem.unreachable,
    );
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestClaimFailedTitle), findsOneWidget);
    world.oneOffs.linkFailure = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestJoinConfirm), findsOneWidget);
    expect(world.oneOffs.claims, isEmpty);
  });

  testWidgets('a Join that didn\'t go through is sent again without asking '
      'twice', (tester) async {
    final world = samWasGoing();
    world.oneOffs.claimFailure = const OneOffsFailure(
      OneOffsProblem.unreachable,
    );
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestClaimFailedTitle), findsOneWidget);
    world.oneOffs.claimFailure = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestClaimTitle('Sam')), findsOneWidget);
  });

  testWidgets('a link whose guest is gone says so and goes home', (
    tester,
  ) async {
    final world = OneOffWorld();
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(guestLink('ABCD2345', 'tok-gone'));
    await tester.pump();
    await tester.pump();
    await toastIn(tester);
    expect(find.text(strings.guestClaimBadLink), findsOneWidget);
    await tester.pumpAndSettle();
    expect(whereNow(tester), isNot(AppRoutes.guestClaiming));
    expect(find.text(strings.guestClaimOpen), findsNothing);
  });

  testWidgets('a link with no token opens its event for the host', (
    tester,
  ) async {
    final world = OneOffWorld();
    world.oneOffs.links[world.gameNight] = 'WXYZ6789';
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(EventLinks.build('WXYZ6789'));
    await tester.pumpAndSettle();
    expect(whereNow(tester), AppRoutes.oneOffEvent);
    expect(find.text('Game night at mine'), findsWidgets);
    expect(world.browser.openedInApp, isEmpty);
  });

  testWidgets('a link with no token the app can\'t open says so', (
    tester,
  ) async {
    final world = OneOffWorld();
    final links = FakeIncomingLinks();
    await world.pump(tester, incomingLinks: links);
    links.open(EventLinks.build('QRST2345'));
    await tester.pump();
    await tester.pump();
    await toastIn(tester);
    // No web domain in a test build: no page to open in the browser.
    expect(world.browser.openedInApp, isEmpty);
    expect(find.text(strings.eventLinkCantOpen), findsOneWidget);
  });

  testWidgets('the question and You\'re in hold on the smallest phone at the '
      'largest text', (tester) async {
    final world = samWasGoing();
    final links = FakeIncomingLinks();
    await world.pump(
      tester,
      incomingLinks: links,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    links.open(guestLink('ABCD2345', 'tok-sam'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.guestJoinConfirm));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestClaimOpen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
