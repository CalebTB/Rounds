// Home's Up next and No plans yet hold on the smallest, an everyday and the
// largest phone, at 1x, 2x and about 3.1x text, with Bold Text off and on:
// every line and button can be seen and reached, and no word breaks.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../events/events_support.dart';
import 'home_support.dart';

/// A title and a place as long as the server takes: 60 characters each.
const longTitle =
    'Saturday Morning Pancake Supper Club Annual Holiday Bash!!!!';
const longPlace =
    'The big yellow house at the very end of Maple Street, Apt 2B';

void main() {
  setUpAll(loadRoboto);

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

        Future<void> expectUpNextWhole(
          WidgetTester tester,
          List<String> lines, {
          Set<String> widerThanBox = const {},
        }) async {
          expect(tester.takeException(), isNull);
          await expectReachable(
            tester,
            find.byType(BrandLockup),
            tappable: false,
          );
          for (final line in lines) {
            await expectReachable(tester, onHome(line), tappable: false);
          }
          final card = find.byType(UpNextCard);
          for (final part in [AppChip, DateTile]) {
            await expectReachable(
              tester,
              find.descendant(of: card, matching: find.byType(part)),
              tappable: false,
            );
          }
          // A card taller than the screen takes a tap at its top.
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          expect(card.hitTestable(at: Alignment.topCenter), findsOneWidget);
          // Coming up's birthday row (Sprint 8) ends its lines in "…" by
          // design, as an event card does.
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(HomeScreen),
            widerThanBox: widerThanBox,
          );
          expect(tester.takeException(), isNull);
        }

        testWidgets('the board\'s Up next: nothing is cut off $where', (
          tester,
        ) async {
          boldIfAsked(tester);
          final world = EventsWorld.of(sam, [sam, jordan, alex, riley])
            ..add(
              'Friendsgiving',
              central(saturday, 17),
              place: 'Jordan’s place',
              answers: {
                jordan: RsvpResponse.going,
                alex: RsvpResponse.going,
                riley: RsvpResponse.going,
                sam: RsvpResponse.no,
              },
            );
          await world.pump(tester, phone: phone, textScale: scale);
          await expectUpNextWhole(tester, [
            strings.tabHome,
            strings.homeUpNext.toUpperCase(),
            'Friendsgiving',
            '5 PM · Jordan’s place',
          ]);
        });

        testWidgets('a long title and place wrap whole $where', (tester) async {
          boldIfAsked(tester);
          final world = EventsWorld.of(sam, [sam, jordan])
            ..add(
              longTitle,
              central(saturday, 17, 30),
              place: longPlace,
              answers: {jordan: RsvpResponse.going},
            );
          await world.pump(tester, phone: phone, textScale: scale);
          await expectUpNextWhole(tester, [longTitle, '5:30 PM · $longPlace']);
        });

        testWidgets('nobody going, the chip beside a long title and place: '
            'nothing is cut off $where', (tester) async {
          boldIfAsked(tester);
          final world = EventsWorld.of(sam, [sam, jordan])
            ..add(longTitle, central(saturday, 17, 30), place: longPlace);
          await world.pump(tester, phone: phone, textScale: scale);
          await expectUpNextWhole(tester, [longTitle, '5:30 PM · $longPlace']);
        });

        testWidgets('every event over, No plans yet: nothing is cut off '
            '$where', (tester) async {
          boldIfAsked(tester);
          final world = EventsWorld.of(sam, [sam, jordan])
            ..add('Last night', central(const CalendarDay(2026, 11, 27), 20));
          await world.pump(tester, phone: phone, textScale: scale);
          for (final line in [
            strings.eventsEmptyTitle,
            strings.eventsEmptyMessage(usuals),
          ]) {
            await expectReachable(tester, onHome(line), tappable: false);
          }
          await expectReachable(
            tester,
            buttonNamed(strings.eventsStartEvent),
            whole: true,
          );
          expectNoBrokenWords(tester, within: find.byType(HomeScreen));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
