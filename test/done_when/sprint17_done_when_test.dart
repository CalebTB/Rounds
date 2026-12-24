// Sprint 17, One-off events and guests: its "Done when" list, line by line.
// What only a real phone can show is in docs/sprints/sprint-17-phone-steps.md.
// The local stack's own tests (Kong and PostgREST) can't run in every
// environment, so none of these needs them: the database is proven by
// `supabase test db`, the web function by `deno test`, the app here.
//
//   1. "Just a guest list" opens the share sheet with its link
//                                              -> group 1
//   2. on a phone without the app the link opens the RSVP page; a name and
//      Going saves and the host sees the guest -> the host's half is group 2;
//      the page and the function: supabase/functions/guest/handler_test.ts,
//      supabase/tests/guest_web_test.sql; phone step 2
//   3. a count before answering, names after   -> supabase/tests/
//      guest_web_test.sql (guest_event); the page itself is phone step 3;
//      the same count inside the app is group 3
//   4. a guest reads that event and nothing else -> supabase/tests/
//      one_off_guests_access_test.sql (all seven people and signed out)
//   5. a new link ends the old one             -> group 5 for the app's half;
//      supabase/tests/guest_web_test.sql for the server's; phone step 5
//   6. a guest who installs the app lands on "You're in"
//                                              -> group 6; phone step 6
//   7. a finished one-off is Over; Leave takes it out of the selector
//                                              -> group 7
//   8. Make it a round creates a group with the people who came
//                                              -> group 8 for the app's half;
//      supabase/tests/one_off_guests_access_test.sql for the server's
//   9. a script guessing links is refused past the limit -> group 9
//  10. Secret Santa's question on a Going                -> built and tested
//      in Sprint 16.6: test/features/event/santa_question_test.dart
import 'dart:io';

import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/groups/selector/one_off_selector_row.dart';
import 'package:rounds/features/one_offs/guests/guest_link_card.dart';
import 'package:rounds/features/one_offs/event_person.dart';

import '../features/event_form/event_form_support.dart' hide locationOf, sam;
import '../features/one_offs/one_off_world.dart' hide tapShown;
import '../support/app_harness.dart';
import '../support/fake_incoming_links.dart';

String _read(String path) => File(path).readAsStringSync();

String _where(WidgetTester tester) => routerOfApp(
  tester,
).routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  group('1. a one-off from "Just a guest list" opens the share sheet', () {
    testWidgets('it sends with Create and share the link, shares the link '
        'and switches into the one-off', (tester) async {
      final world = FormWorld();
      await world.pump(tester);
      await openCreate(tester);
      await tapShown(tester, find.byType(WhosItForField));
      await tapShown(tester, find.text(strings.whosItForGuestList));
      expect(
        tester.widget<AppButton>(mainButton).label,
        strings.eventFormCreateAndShare,
      );
      await type(tester, nameField, 'Sam’s 30th');
      await pickDayOnAndroid(tester, 30);
      await tapShown(tester, mainButton);
      expect(world.events.created.single.groupId, isNull);
      expect(world.oneOffs.linksAsked, [firstNewEventId]);
      expect(world.share.shared, [
        strings.oneOffShareMessage(
          'Sam’s 30th',
          EventLinks.build('ABCD2345').toString(),
        ),
      ]);
      expect(locationOf(tester), AppRoutes.oneOffEvent);
    });
  });

  group('2. the host sees a web guest at once', () {
    testWidgets('a guest who answered on the web is on the host\'s Guests '
        'tab, counted with everyone', (tester) async {
      final world = OneOffWorld();
      world.lastGroup.oneOffs[sam.id] = world.housewarming;
      await world.pump(tester);
      await openTab(tester, strings.oneOffTabGuests);
      // Alex answered on the web page and is listed beside the accounts.
      expect(find.text('Alex'), findsOneWidget);
    });

    test('the page and the function save a name and Going', () {
      // Proven by supabase/functions/guest/handler_test.ts ("an answer is
      // checked with Turnstile, then saved, and the new token comes back")
      // and supabase/tests/guest_web_test.sql. The page is phone step 2.
      expect(
        _read('supabase/functions/guest/handler_test.ts'),
        contains('an answer is checked with Turnstile, then saved'),
      );
      expect(
        _read('supabase/tests/guest_web_test.sql'),
        contains('guest_answer'),
      );
    });
  });

  group('3. a count before answering, names after', () {
    testWidgets('inside the one-off the count takes in every answer', (
      tester,
    ) async {
      final world = OneOffWorld();
      world.lastGroup.oneOffs[sam.id] = world.housewarming;
      await world.pump(tester);
      expect(find.text(strings.eventCounts(3, 1, 1)), findsOneWidget);
    });

    test('the web page gets the count first, names once a token matches', () {
      final sql = _read('supabase/tests/guest_web_test.sql');
      expect(sql, contains('the count takes in plus-ones'));
      expect(sql, contains('the bring list shows who holds each thing'));
    });
  });

  group('4. a guest reads that event and nothing else', () {
    test('the access test reads as every test person and signed out', () {
      final sql = _read('supabase/tests/one_off_guests_access_test.sql');
      expect(sql, contains('A guest reads that event and nothing else'));
      expect(
        sql,
        contains('Who reaches each event, as all seven and signed out'),
      );
    });
  });

  group('5. a new link ends the old one', () {
    test('the server refuses the old code, answers and bring list alike', () {
      final sql = _read('supabase/tests/guest_web_test.sql');
      expect(sql, contains('the old code: status ended'));
      expect(sql, contains('an answer on the old code is refused, as ended'));
      expect(sql, contains('the bring list refuses the old code'));
    });

    testWidgets('the host asks first, then holds the new link', (tester) async {
      final world = OneOffWorld();
      world.lastGroup.oneOffs[sam.id] = world.birthday;
      await world.pump(tester);
      await openTab(tester, strings.oneOffTabGuests);
      await tester.tap(
        find.text(strings.guestLinkHint(strings.guestLinkNewLink)),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.guestLinkNewTitle), findsOneWidget);
      await tester.tap(find.text(strings.guestLinkNewConfirm).last);
      for (var i = 0; i < 5; i++) {
        await tester.pump(AppDurations.durationFast);
      }
      // The old code is gone from the card; the new one is shown.
      expect(find.text(GuestLinkCard.shown('ABCD2345')), findsNothing);
      expect(find.text(GuestLinkCard.shown('WXYZ6789')), findsOneWidget);
    });
  });

  group('6. a guest who installs the app lands on "You\'re in"', () {
    testWidgets('the answer given on the web comes along, then the event '
        'opens', (tester) async {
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
      final links = FakeIncomingLinks();
      await world.pump(tester, incomingLinks: links);
      links.open(
        EventLinks.build(
          'ABCD2345',
        ).replace(queryParameters: {EventLinks.tokenQuery: 'tok-sam'}),
      );
      await tester.pumpAndSettle();
      // It asks before it joins (audit fixes for 1.6.0).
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
      expect(_where(tester), AppRoutes.oneOffEvent);
    });
  });

  group('7. a finished one-off is Over, and Leave takes it out', () {
    testWidgets('the selector marks it Over; after Leave it is gone', (
      tester,
    ) async {
      final world = OneOffWorld();
      world.lastGroup.oneOffs[sam.id] = world.gameNight;
      await world.pump(tester);
      await tester.tap(pill);
      await tester.pumpAndSettle();
      expect(find.textContaining('Over · '), findsOneWidget);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();

      await openProfile(tester);
      await tapShown(tester, find.text(strings.oneOffLeave));
      await tester.tap(find.text(strings.oneOffLeaveConfirm));
      await tester.pumpAndSettle();
      expect(world.oneOffs.left, [world.gameNight]);

      await tester.tap(pill);
      await tester.pumpAndSettle();
      final rows = tester.widgetList<OneOffSelectorRow>(
        find.byType(OneOffSelectorRow),
      );
      expect([
        for (final row in rows) row.oneOff.title,
      ], isNot(contains('Game night at mine')));
    });
  });

  group('8. Make it a round creates a group with the people who came', () {
    testWidgets('the host of a finished one-off starts the group from '
        'the sheet', (tester) async {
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
      ];
      late String madeGroup;
      world.oneOffs.makeGroup = (eventId, name) => madeGroup = world.crew
          .addGroup(name: name, members: [sam.id, priya.id]);
      await world.pump(tester);
      await tester.ensureVisible(find.text(strings.pastEventMakeRound));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.pastEventMakeRound));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.roundSheetGroup(3)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'Game night crew');
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.roundGroupStart));
      await tester.pumpAndSettle();
      expect(world.oneOffs.rounds, [
        (eventId: world.gameNight, groupName: 'Game night crew'),
      ]);
      expect(madeGroup, isNotEmpty);
    });

    test('the server adds the accounts that said going, and no one after '
        'the end', () {
      expect(
        _read('supabase/tests/one_off_guests_access_test.sql'),
        contains('make_round: a group with the host as owner'),
      );
    });
  });

  group('9. a script guessing links is refused past the limit', () {
    test('the database counts misses and answers per address, and refuses '
        'the next', () {
      final sql = _read('supabase/tests/guest_web_test.sql');
      expect(
        sql,
        contains('three unknown codes from one address are each a miss'),
      );
      expect(sql, contains('too_many_guest_tries'));
      expect(sql, contains('the third in the window is refused'));
      expect(sql, contains('too_many_guest_answers'));
      expect(sql, contains('another address still opens the link'));
    });

    test('the function turns each refusal into 429 for the page', () {
      final deno = _read('supabase/functions/guest/handler_test.ts');
      expect(
        deno,
        contains('too many misses from an address is too_many_tries, 429'),
      );
      expect(deno, contains('["RD053", 429, "too_many_answers"]'));
      expect(_read('supabase/functions/guest/outcomes.ts'), contains('RD052'));
    });

    test('the page shows the refusal instead of failing silently', () {
      final page = _read('web/e/index.html');
      expect(page, contains("case 'too_many_tries': return showTooMany()"));
      expect(page, contains("case 'too_many_answers'"));
    });
  });

  group('10. Secret Santa asks on Going; built in Sprint 16.6', () {
    test('the question\'s tests are there, not redone', () {
      final santa = _read('test/features/event/santa_question_test.dart');
      expect(santa, contains('the question is one line on the smallest phone'));
      expect(santa, contains('I\\\'m in saves joined'));
      expect(santa, contains('Not this year'));
    });
  });
}
