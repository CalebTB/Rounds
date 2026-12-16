// Chat piece 6, Part B: the host's "haven't answered" row on an event's
// chat card (V2ChatCardWaiting), against nudges-1's server on a fake.
// Done when 5 and 6 (chat-6 plan).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';

import 'host_row_kit.dart';

void main() {
  group('Done when 5: the host sees who hasn’t answered', () {
    testWidgets('faces, "3 haven’t answered", the line and Nudge 3', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      expect(find.text('3 haven’t answered'), findsOneWidget);
      expect(find.text('One push each. Rounds asks politely.'), findsOneWidget);
      expect(find.text('Nudge 3'), findsOneWidget);
      expect(find.byType(AppAvatarStack), findsOneWidget);
      expect(kit.server.reads, [lunch]);
    });

    testWidgets('Nudge sends one answer nudge each and reads Nudged today', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      await tester.tap(find.text('Nudge 3'));
      await tester.pumpAndSettle();
      expect(kit.server.nudged, [(lunch, alex), (lunch, mia), (lunch, jordan)]);
      expect(find.text('Nudged today'), findsOneWidget);
      expect(find.text('Nudge 3'), findsNothing);
      expect(find.text('You can nudge again tomorrow.'), findsOneWidget);
      expect(find.text('3 haven’t answered'), findsOneWidget);
    });

    testWidgets('a friend sees the card without it, and nothing is read', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester, viewerId: sam);
      expect(find.text('3 haven’t answered'), findsNothing);
      expect(kit.server.reads, isEmpty);
    });

    testWidgets('signed out, it shows nothing', (tester) async {
      final kit = HostRowKit();
      await kit.pump(tester, viewerId: null);
      expect(find.text('3 haven’t answered'), findsNothing);
    });

    testWidgets('once everyone answered, it shows nothing', (tester) async {
      final kit = HostRowKit();
      await kit.pump(tester, card: lunchCard(answered: 9));
      expect(find.text('Nudge 3'), findsNothing);
      expect(kit.server.reads, isEmpty);
    });

    testWidgets('once the event has started, it shows nothing', (tester) async {
      final kit = HostRowKit(now: lunchStarts);
      await kit.pump(tester);
      expect(find.text('Nudge 3'), findsNothing);
      expect(kit.server.reads, isEmpty);
    });

    testWidgets('an all-day event shows it the day before, not on the day', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(
        tester,
        card: lunchCard(start: StartsOn(const CalendarDay(2026, 11, 29))),
      );
      expect(find.text('Nudge 3'), findsOneWidget);
      await kit.pump(
        tester,
        card: lunchCard(start: StartsOn(const CalendarDay(2026, 11, 28))),
      );
      expect(find.text('Nudge 3'), findsNothing);
    });

    testWidgets('a cancelled event or a date poll shows nothing', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester, card: lunchCard(state: ChatCardState.cancelled));
      expect(find.text('Nudge 3'), findsNothing);
      await kit.pump(tester, card: lunchCard(state: ChatCardState.polling));
      expect(find.text('Nudge 3'), findsNothing);
    });

    testWidgets('nobody left on the server’s list shows nothing', (
      tester,
    ) async {
      final kit = HostRowKit(waiting: const CardWaiting(people: []));
      await kit.pump(tester);
      expect(find.textContaining('answered'), findsNothing);
    });

    testWidgets('a failed read shows nothing', (tester) async {
      final kit = HostRowKit()
        ..server.failure = const NudgeFailure(NudgeProblem.unreachable);
      await kit.pump(tester);
      expect(find.textContaining('answered'), findsNothing);
    });

    testWidgets('a friend answering reads the list again and counts down', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      kit.server.held[lunch] = const CardWaiting(
        people: [
          CardWaitingPerson(id: mia, name: 'Mia'),
          CardWaitingPerson(id: jordan, name: 'Jordan'),
        ],
      );
      kit.card = lunchCard(answered: 7);
      await tester.pumpAndSettle();
      expect(kit.server.reads, [lunch, lunch]);
      expect(find.text('2 haven’t answered'), findsOneWidget);
      expect(find.text('Nudge 2'), findsOneWidget);
    });

    testWidgets('one left reads "1 hasn’t answered"', (tester) async {
      final kit = HostRowKit(
        waiting: const CardWaiting(
          people: [CardWaitingPerson(id: alex, name: 'Alex')],
        ),
      );
      await kit.pump(tester, card: lunchCard(answered: 8));
      expect(find.text('1 hasn’t answered'), findsOneWidget);
      expect(find.text('Nudge 1'), findsOneWidget);
    });

    testWidgets('tapping the words opens Who hasn’t in the chat’s tab', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      await tester.tap(find.text('3 haven’t answered'));
      await tester.pumpAndSettle();
      expect(find.text('Who hasn’t $lunch'), findsOneWidget);
    });
  });

  group('Done when 6: a second Nudge inside 24 hours sends nothing', () {
    testWidgets('after Who hasn’t’s Nudge all, the card reads Nudged today '
        'and when it comes back', (tester) async {
      final kit = HostRowKit(
        waiting: CardWaiting(
          people: waitingThree.people,
          nudgeAllBackAt: saturdayNoon.add(const Duration(hours: 8)),
        ),
      );
      await kit.pump(tester);
      expect(find.text('Nudge 3'), findsNothing);
      expect(find.text('Nudged today'), findsOneWidget);
      expect(find.text('You can nudge again at 8:30 PM.'), findsOneWidget);
    });

    testWidgets('back tomorrow reads "tomorrow"', (tester) async {
      final kit = HostRowKit(
        waiting: CardWaiting(
          people: waitingThree.people,
          nudgeAllBackAt: saturdayNoon.add(const Duration(hours: 20)),
        ),
      );
      await kit.pump(tester);
      expect(find.text('You can nudge again tomorrow.'), findsOneWidget);
    });

    testWidgets('refused as too soon, it sends nothing and says when', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      // Who hasn't nudged meanwhile, on another screen.
      kit.server.held[lunch] = CardWaiting(
        people: waitingThree.people,
        nudgeAllBackAt: saturdayNoon.add(const Duration(hours: 3)),
      );
      await tester.tap(find.text('Nudge 3'));
      await tester.pumpAndSettle();
      expect(kit.server.nudged, isEmpty);
      expect(find.text('Nudged today'), findsOneWidget);
      expect(find.text('You can nudge again at 3:30 PM.'), findsOneWidget);
      expect(find.textContaining('Couldn’t'), findsNothing);
    });

    testWidgets('once everyone had a single nudge today, it reads nudged', (
      tester,
    ) async {
      final earlier = saturdayNoon.subtract(const Duration(hours: 2));
      final kit = HostRowKit(
        waiting: CardWaiting(
          people: [
            for (final person in waitingThree.people)
              CardWaitingPerson(
                id: person.id,
                name: person.name,
                nudgedAt: earlier,
              ),
          ],
        ),
      );
      await kit.pump(tester);
      expect(find.text('Nudged today'), findsOneWidget);
    });
  });

  group('when Nudge doesn’t get through', () {
    testWidgets('offline, a toast offers Retry and Nudge stays', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      kit.server.failure = const NudgeFailure(NudgeProblem.unreachable);
      await tester.tap(find.text('Nudge 3'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Couldn’t send the nudges. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Nudge 3'), findsOneWidget);

      kit.server.failure = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(kit.server.nudged, hasLength(3));
      expect(find.text('Nudged today'), findsOneWidget);
    });

    testWidgets('everyone answered meanwhile: a toast, and the row goes', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      kit.server.held[lunch] = const CardWaiting(people: []);
      await tester.tap(find.text('Nudge 3'));
      // A confirm toast leaves by itself, so it is looked for as it
      // shows.
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(
        find.text('Everyone has answered, so there’s no need to nudge'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(find.text('3 haven’t answered'), findsNothing);
    });

    testWidgets('the event changed: a toast that reads it again', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      kit.server.failure = const NudgeFailure(NudgeProblem.cancelled);
      await tester.tap(find.text('Nudge 3'));
      await tester.pumpAndSettle();
      expect(
        find.text('Couldn’t nudge. Something changed since this loaded.'),
        findsOneWidget,
      );
    });

    testWidgets('while it sends, Nudge can’t be tapped twice', (tester) async {
      final kit = HostRowKit();
      final hold = Completer<void>();
      kit.server.hold = hold.future;
      await kit.pump(tester);
      await tester.tap(find.text('Nudge 3'));
      await tester.pump();
      expect(find.text('Nudging'), findsWidgets);
      await tester.tap(find.text('Nudge 3'), warnIfMissed: false);
      hold.complete();
      await tester.pumpAndSettle();
      expect(kit.server.nudged, hasLength(3));
    });
  });

  group('layout and motion', () {
    for (final width in [320.0, 430.0]) {
      testWidgets('holds at ${width.toInt()} points at the largest text', (
        tester,
      ) async {
        final kit = HostRowKit();
        await kit.pump(tester, width: width, textScale: 2);
        expect(tester.takeException(), isNull);
        expect(find.text('3 haven’t answered'), findsOneWidget);
        await tester.tap(find.text('Nudge 3'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Nudged today'), findsOneWidget);
      });
    }

    testWidgets('Nudge settles into Nudged today over durationBase', (
      tester,
    ) async {
      final kit = HostRowKit();
      await kit.pump(tester);
      await tester.tap(find.text('Nudge 3'));
      await tester.pump();
      await tester.pump();
      // Both faces show while the button settles.
      expect(find.text('Nudged today'), findsOneWidget);
      expect(find.text('Nudge 3'), findsOneWidget);
      await tester.pump(AppDurations.durationFast);
      // Still settling at durationFast.
      expect(find.text('Nudge 3'), findsOneWidget);
      await tester.pump(AppDurations.durationBase);
      await tester.pump();
      expect(find.text('Nudge 3'), findsNothing);
    });

    testWidgets('with Reduce Motion on, it crossfades fast', (tester) async {
      final kit = HostRowKit();
      await kit.pump(tester, reduceMotion: true);
      await tester.tap(find.text('Nudge 3'));
      await tester.pump();
      await tester.pump();
      await tester.pump(AppDurations.durationFast);
      await tester.pump(AppDurations.durationPress);
      expect(find.text('Nudge 3'), findsNothing);
      expect(find.text('Nudged today'), findsOneWidget);
    });
  });
}
