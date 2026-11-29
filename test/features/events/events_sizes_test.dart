// The Events tab holds on the smallest, an everyday and the largest phone,
// at 1x, 2x and about 3.1x text, with Bold Text off and on: every card,
// heading and button can be seen and reached, and no word breaks, in each
// state and with long content.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/events_skeleton.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// A title and a place as long as the server takes: 60 characters each.
const longTitle =
    'Saturday Morning Pancake Supper Club Annual Holiday Bash!!!!';
const longPlace =
    'The big yellow house at the very end of Maple Street, Apt 2B';

/// The board's events, and a long one, with each answer.
EventsWorld boardWorld({String? groupName}) {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley]);
  world
    ..add(
      'Friendsgiving',
      central(saturday, 17),
      place: 'Jordan’s place',
      answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
    )
    ..add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      place: 'Sam’s',
      answers: {sam: RsvpResponse.no},
    )
    ..add('Holiday party', central(december(12), 20), place: 'Marcus’s')
    ..add(
      'Secret Santa swap',
      central(december(19), 18),
      place: 'Priya’s',
      answers: {sam: RsvpResponse.maybe},
    );
  return world;
}

/// Each card is on screen once scrolled to, inside the screen's width, and
/// takes a tap; its chip and tile are whole.
Future<void> expectCardsReachable(WidgetTester tester) async {
  final cards = find.byType(EventCard);
  for (var i = 0; i < cards.evaluate().length; i++) {
    final card = cards.at(i);
    final chip = find.descendant(of: card, matching: find.byType(AppChip));
    await expectReachable(tester, chip, tappable: false);
    final tile = find.descendant(of: card, matching: find.byType(DateTile));
    await expectReachable(tester, tile, tappable: false);
    final box = tester.getRect(card);
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(tester.view.physicalSize.width));
    expect(card.hitTestable(), findsOneWidget);
  }
}

void main() {
  setUpAll(loadRoboto);

  test('the long words are as long as the server takes', () {
    expect(longTitle.runes.length, 60);
    expect(longPlace.runes.length, 60);
  });

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        final where =
            'on the ${phone.name} at ${scale}x text'
            '${bold ? ', with Bold Text' : ''}';

        void boldIfAsked(WidgetTester tester) {
          if (!bold) return;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(boldText: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }

        testWidgets('the board\'s events: nothing is cut off $where', (
          tester,
        ) async {
          boldIfAsked(tester);
          await boardWorld().openEvents(tester, phone: phone, textScale: scale);
          expect(tester.takeException(), isNull);
          await expectReachable(tester, topBarText(strings.tabEvents));
          await expectReachable(tester, onEvents('THIS WEEK'));
          await expectReachable(tester, onEvents('DECEMBER'));
          await expectCardsReachable(tester);
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(EventsScreen),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('long titles and places, and many events: nothing is '
            'cut off, and no word breaks $where', (tester) async {
          boldIfAsked(tester);
          final world = boardWorld();
          for (var day = 20; day <= 31; day++) {
            world.add(
              longTitle,
              central(december(day), 18, 30),
              place: longPlace,
              answers: {sam: RsvpResponse.values[day % 3]},
            );
          }
          await world.openEvents(tester, phone: phone, textScale: scale);
          expect(tester.takeException(), isNull);
          await expectCardsReachable(tester);
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(EventsScreen),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('No plans yet, for a group with a long name: nothing is '
            'cut off $where', (tester) async {
          boldIfAsked(tester);
          await EventsWorld.of(sam, [
            sam,
          ]).openEvents(tester, phone: phone, textScale: scale);
          for (final line in [
            strings.eventsEmptyTitle,
            strings.eventsEmptyMessage(usuals),
          ]) {
            await expectReachable(tester, onEvents(line), tappable: false);
          }
          await expectReachable(
            tester,
            buttonNamed(strings.eventsStartEvent),
            whole: true,
          );
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(EventsScreen),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('couldn\'t load: nothing is cut off $where', (
          tester,
        ) async {
          boldIfAsked(tester);
          final world = boardWorld();
          world.events.upcomingError = const EventsFailure(
            EventsProblem.unreachable,
          );
          await world.openEvents(tester, phone: phone, textScale: scale);
          for (final line in [
            strings.eventsLoadFailedTitle,
            strings.eventsLoadFailedMessage,
          ]) {
            await expectReachable(tester, onEvents(line), tappable: false);
          }
          await expectReachable(
            tester,
            find.descendant(
              of: find.byType(EventsScreen),
              matching: find.widgetWithText(
                AppButton,
                strings.errorStateTryAgain,
              ),
            ),
            whole: true,
          );
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(EventsScreen),
          );
          expect(tester.takeException(), isNull);
        });

        testWidgets('loading: the skeleton fits, and each card that lands '
            'with one-line words is no taller than its skeleton $where', (
          tester,
        ) async {
          boldIfAsked(tester);
          final world = boardWorld();
          world.events.hold = Completer<void>();
          await world.openEvents(
            tester,
            phone: phone,
            textScale: scale,
            settle: false,
          );
          await tester.pump(LoadingTiming.quietFor);
          final skeleton = find.byType(EventsSkeleton);
          expect(skeleton, findsOneWidget);
          expect(tester.takeException(), isNull);
          final held = tester.getRect(
            find.descendant(of: skeleton, matching: find.byType(AppCard)).first,
          );
          expect(held.right, lessThanOrEqualTo(phone.size.width));
          expectNoBrokenWords(tester, within: skeleton);

          world.events.hold!.complete();
          await tester.pumpAndSettle();
          // "Holiday party" and "Secret Santa swap" are words that fit
          // beside the tile wherever one-word titles do.
          for (final title in ['Holiday party', 'Pizza + Mario Kart']) {
            final card = tester.getRect(cardOf(title));
            expect(card.width, held.width, reason: title);
            expect(
              card.height,
              lessThanOrEqualTo(held.height + 0.01),
              reason: title,
            );
          }
        });
      }
    }
  }
}
