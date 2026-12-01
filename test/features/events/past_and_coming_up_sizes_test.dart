// Sprint 5's last screens hold on the smallest, an everyday and the
// largest phone, at 1x, 2x and about 3.1x text: the Events tab's Past view
// (MvpEventsPast), a past event's page (MvpEventPast), and Home with Coming
// up and the choices in its cards (MvpHome). Every line and button can be
// seen and reached, and no word breaks.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/who_came_card.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/events_view.dart';
import 'package:rounds/features/events/past_event_card.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// A title and a place as long as the server takes: 60 characters each.
const longTitle =
    'Saturday Morning Pancake Supper Club Annual Holiday Bash!!!!';
const longPlace =
    'The big yellow house at the very end of Maple Street, Apt 2B';

/// Past events in October and September, one long, one cancelled, one
/// with guests.
EventsWorld pastWorld() {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  final bonfire = world.add(
    'Bonfire night',
    central(const CalendarDay(2026, 10, 17), 19),
    place: 'Sam’s backyard',
    answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
  );
  world.events.putAnswer(bonfire, alex.id, RsvpResponse.going, guests: 5);
  world
    ..add(
      longTitle,
      central(const CalendarDay(2026, 10, 3), 11),
      place: longPlace,
      answers: {riley: RsvpResponse.going},
    )
    ..add('Cabin weekend', central(const CalendarDay(2026, 9, 19), 16));
  world.events.addEvent(
    groupId: world.groupId,
    creatorId: jordan.id,
    title: 'Trivia night',
    start: central(const CalendarDay(2025, 12, 10), 19),
    cancelled: true,
  );
  return world;
}

Future<void> openPast(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppViewSwitch<EventsView>),
      matching: find.text(strings.eventsViewPast),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the Past view: every card, heading and the switch can be '
          'reached, and no word breaks $where', (tester) async {
        await pastWorld().openEvents(tester, phone: phone, textScale: scale);
        await openPast(tester);
        expect(tester.takeException(), isNull);
        for (final option in [
          strings.eventsViewUpcoming,
          strings.eventsViewPast,
        ]) {
          await expectReachable(tester, onEvents(option));
        }
        for (final heading in ['OCTOBER', 'SEPTEMBER', 'DECEMBER 2025']) {
          await expectReachable(tester, onEvents(heading), tappable: false);
        }
        final cards = find.byType(PastEventCard);
        expect(cards, findsNWidgets(4));
        for (var i = 0; i < 4; i++) {
          await expectReachable(
            tester,
            find.descendant(of: cards.at(i), matching: find.byType(DateTile)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onEvents(strings.eventChipCancelled),
          tappable: false,
        );
        await expectReachable(tester, onEvents('8 went'), tappable: false);
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(EventsScreen),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('the Past view with nothing past yet: its words whole '
          '$where', (tester) async {
        final world = EventsWorld.of(sam, [sam, jordan])
          ..add('Pizza + Mario Kart', central(december(3), 19));
        await world.openEvents(tester, phone: phone, textScale: scale);
        await openPast(tester);
        for (final line in [
          strings.eventsPastEmptyTitle,
          strings.eventsPastEmptyMessage,
        ]) {
          await expectReachable(tester, onEvents(line), tappable: false);
        }
        expectNoBrokenWords(tester, within: find.byType(EventsScreen));
        expect(tester.takeException(), isNull);
      });

      for (final long in [false, true]) {
        testWidgets('a past event${long ? ' with a long title and place' : ''}'
            ': its stat, Who came and Do it again whole $where', (
          tester,
        ) async {
          final world = pastWorld();
          final id = world.add(
            long ? longTitle : 'Lake day',
            central(const CalendarDay(2026, 8, 8), 12),
            place: long ? longPlace : 'The lake',
            answers: {
              sam: RsvpResponse.going,
              jordan: RsvpResponse.going,
              alex: RsvpResponse.going,
              riley: RsvpResponse.going,
            },
          );
          world.events.putAnswer(id, riley.id, RsvpResponse.going, guests: 4);
          await world.pump(tester, phone: phone, textScale: scale);
          GoRouter.of(
            tester.element(find.byType(AppTabBar)),
          ).go(AppRoutes.eventOn(AppRoutes.events, id));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final page = find.byType(EventScreen);
          for (final text in [
            strings.pastEventChip,
            '8',
            strings.pastEventWent,
            strings.pastEventWhoCame,
            'You, Jordan, Alex, Riley and 4 guests',
          ]) {
            await expectReachable(
              tester,
              find.descendant(of: page, matching: find.text(text)),
              tappable: false,
            );
          }
          await expectReachable(
            tester,
            find.descendant(
              of: find.byType(WhoCameCard),
              matching: find.byType(AppAvatarStack),
            ),
            tappable: false,
          );
          await expectReachable(
            tester,
            find.descendant(
              of: page,
              matching: find.widgetWithText(
                AppButton,
                strings.pastEventDoItAgain,
              ),
            ),
            whole: true,
          );
          expectNoBrokenWords(tester, within: page);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('Home with Coming up, long titles and the choices in its '
          'cards: everything whole and tappable $where', (tester) async {
        final world = EventsWorld.of(sam, [sam, jordan, alex])
          ..add(
            'Friendsgiving',
            central(saturday, 17),
            place: 'Jordan’s place',
            answers: {jordan: RsvpResponse.going},
          )
          ..add(
            longTitle,
            central(december(3), 19),
            place: longPlace,
            answers: {alex: RsvpResponse.going},
          )
          ..add(
            'Holiday party',
            central(december(12), 20),
            place: 'Marcus’s',
            answers: {sam: RsvpResponse.maybe},
          );
        await world.pump(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        final home = find.byType(HomeScreen);
        await expectReachable(tester, onHome(strings.homeComingUp));
        await expectReachable(tester, onHome(strings.homeSeeAll));
        // Up next and the long one wait on Sam: three choices each.
        final choices = find.descendant(
          of: home,
          matching: find.byType(AppChoice<RsvpResponse>),
        );
        expect(choices, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          for (final label in [
            strings.eventRsvpGoing,
            strings.eventRsvpMaybe,
            strings.homeRsvpCant,
          ]) {
            await expectReachable(
              tester,
              find.descendant(of: choices.at(i), matching: find.text(label)),
            );
          }
        }
        final cards = find.byType(ComingUpCard);
        for (var i = 0; i < 2; i++) {
          await expectReachable(
            tester,
            find.descendant(of: cards.at(i), matching: find.byType(AppChip)),
            tappable: false,
          );
        }
        expectNoBrokenWordsWithEllipses(tester, within: home);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
