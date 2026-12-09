// Sprint 16.6: "Join Secret Santa too?" inside the event page's RSVP card
// (MvpSantaEventAsk; Motions 35 · Santa ask, 36 · Santa in, 37 · Santa
// no). A Going tap from anything else asks, on an event with Secret Santa
// whose swap isn't drawn and which you haven't answered; Maybe, Can't go
// and an RSVP that didn't save never ask and close it. While it asks the
// Secret Santa card and "Bringing anyone?" fold away; an answer folds it
// and brings them back. With Reduce Motion on it is one fast crossfade.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/santa_event_card.dart';
import 'package:rounds/features/event/santa_question.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';

import '../../support/app_harness.dart';
import '../../support/fake_santa_repository.dart';
import '../../support/real_font.dart';
import 'event_test_kit.dart';

/// Friendsgiving with Secret Santa on, Alex signed in: a $30 limit, and
/// Sam and Jordan in.
class _SantaWorld {
  _SantaWorld({SantaAnswer? mine, bool drawn = false})
    : world = EventWorld(alex) {
    id = world.friendsgiving(secretSanta: true);
    santa =
        FakeSantaRepository(
            caller: () => world.auth.current?.id,
            eventId: id,
            groupId: world.groupId,
            hostId: jordan.id,
            members: [
              for (final person in [sam, jordan, alex]) person.id,
            ],
          )
          ..budgetCents = 3000
          ..answers[sam.id] = SantaAnswer.joined
          ..answers[jordan.id] = SantaAnswer.joined;
    if (mine != null) santa.answers[alex.id] = mine;
    if (drawn) santa.drawnAt = DateTime.utc(2026, 12, 10, 20);
  }

  final EventWorld world;
  late final String id;
  late final FakeSantaRepository santa;

  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await world.pump(tester, santa: santa, phone: phone, textScale: textScale);
    await openEvent(tester, id);
  }
}

Finder get question => onEvent(find.byType(SantaQuestion));
Finder get santaCard => onEvent(find.byType(SantaEventCard));
Finder get bringingAnyone => onEvent(find.text(strings.eventBringingAnyone));

/// Taps the question's [label] button, scrolled into view, and lets it
/// settle unless [settle] is false.
Future<void> tapQuestion(
  WidgetTester tester,
  String label, {
  bool settle = true,
}) async {
  final button = find.descendant(of: question, matching: find.text(label));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  if (settle) await tester.pumpAndSettle();
}

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('Going asks when you haven\'t answered: the question opens '
      'durationFast after the tap, and the Secret Santa card and "Bringing '
      'anyone?" fold away', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    expect(santaCard, findsOneWidget);

    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(question, findsNothing);
    expect(santaCard, findsOneWidget);

    await tester.pumpAndSettle();
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(question, findsOneWidget);
    expect(
      find.descendant(
        of: question,
        matching: find.text(strings.eventSantaQuestionTitle),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.eventSantaQuestionLine(30, 2)), findsOneWidget);
    expect(santaCard, findsNothing);
    expect(bringingAnyone, findsNothing);
  });

  for (final label in [strings.eventRsvpMaybe, strings.eventRsvpCantGo]) {
    testWidgets('$label never asks', (tester) async {
      final santa = _SantaWorld();
      await santa.open(tester);
      await answer(tester, label);
      expect(question, findsNothing);
      expect(santaCard, findsOneWidget);
    });
  }

  for (final mine in SantaAnswer.values) {
    testWidgets('someone who answered ${mine.name} isn\'t asked', (
      tester,
    ) async {
      final santa = _SantaWorld(mine: mine);
      await santa.open(tester);
      await answer(tester, strings.eventRsvpGoing);
      expect(question, findsNothing);
      expect(santaCard, findsOneWidget);
      expect(bringingAnyone, findsOneWidget);
    });
  }

  testWidgets('nobody is asked once names are drawn', (tester) async {
    final santa = _SantaWorld(drawn: true);
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    expect(question, findsNothing);
    expect(santaCard, findsOneWidget);
  });

  testWidgets('I\'m in saves joined and folds the question; the card comes '
      'back saying You\'re in, one more in', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);

    await tapQuestion(tester, strings.eventSantaQuestionIn, settle: false);
    await tester.pump();
    // The card waits durationFast before it comes back.
    expect(santaCard, findsNothing);
    await tester.pumpAndSettle();
    expect(question, findsNothing);
    expect(santa.santa.answered.single.answer, SantaAnswer.joined);
    expect(santaCard, findsOneWidget);
    expect(
      find.descendant(
        of: santaCard,
        matching: find.text(strings.eventSantaYoureIn),
      ),
      findsOneWidget,
    );
    expect(
      find.text(strings.eventSantaSummaryOpenWithLimit(30, 3)),
      findsOneWidget,
    );
    expect(bringingAnyone, findsOneWidget);
    expect(rsvp(tester).picked, RsvpResponse.going);
  });

  testWidgets('Not this year saves it and folds the question; the card '
      'comes back as it was, saying Not this year', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    await tapQuestion(tester, strings.eventSantaQuestionOut);

    expect(question, findsNothing);
    expect(santa.santa.answered.single.answer, SantaAnswer.notThisYear);
    expect(
      find.descendant(
        of: santaCard,
        matching: find.text(strings.eventSantaNotThisYear),
      ),
      findsOneWidget,
    );
    expect(
      find.text(strings.eventSantaSummaryOpenWithLimit(30, 2)),
      findsOneWidget,
    );

    // Stored, so never asked again.
    await answer(tester, strings.eventRsvpMaybe);
    await answer(tester, strings.eventRsvpGoing);
    expect(question, findsNothing);
  });

  testWidgets('a Santa save that fails says so, with Retry', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    santa.santa.answerFailure = const SantaFailure(SantaProblem.unreachable);
    await tapQuestion(tester, strings.eventSantaQuestionIn);

    expect(question, findsNothing);
    expect(find.text(strings.santaAnswerFailed).hitTestable(), findsOneWidget);
    expect(
      find.descendant(
        of: santaCard,
        matching: find.text(strings.eventSantaAsk),
      ),
      findsOneWidget,
    );

    santa.santa.answerFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: santaCard,
        matching: find.text(strings.eventSantaYoureIn),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a Maybe pick closes the question', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    expect(question, findsOneWidget);

    await answer(tester, strings.eventRsvpMaybe);
    expect(question, findsNothing);
    expect(santaCard, findsOneWidget);
    expect(santa.santa.answered, isEmpty);
  });

  testWidgets('an RSVP that doesn\'t save closes the question', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    santa.world.events.answerFailure = const EventsFailure(
      EventsProblem.unreachable,
    );
    await answer(tester, strings.eventRsvpGoing);

    expect(rsvp(tester).picked, isNull);
    expect(question, findsNothing);
    expect(santaCard, findsOneWidget);
    expect(find.text(strings.eventRsvpFailed).hitTestable(), findsOneWidget);
  });

  group('at real widths', () {
    setUpAll(loadRoboto);

    testWidgets('the question is one line on the smallest phone', (
      tester,
    ) async {
      final santa = _SantaWorld();
      await santa.open(tester, phone: smallestPhone);
      await answer(tester, strings.eventRsvpGoing);

      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: question,
          matching: find.text(strings.eventSantaQuestionTitle),
        ),
      );
      final painter = TextPainter(
        text: paragraph.text,
        textDirection: paragraph.textDirection,
        textScaler: paragraph.textScaler,
      )..layout(maxWidth: paragraph.size.width);
      addTearDown(painter.dispose);
      expect(painter.computeLineMetrics(), hasLength(1));
      expect(paragraph.maxLines, isNull, reason: 'it wraps at large sizes');
    });

    testWidgets('on the smallest phone at the largest text the question '
        'holds: no overflow, and every word of it shows', (tester) async {
      final santa = _SantaWorld();
      await santa.open(
        tester,
        phone: smallestPhone,
        textScale: largestTextScale,
      );
      // At this size the RSVP and the question sit below the first screen.
      final going = find.descendant(
        of: onEvent(find.byType(AppChoice<RsvpResponse>)),
        matching: find.text(strings.eventRsvpGoing),
      );
      await tester.ensureVisible(going);
      await tester.pumpAndSettle();
      await answer(tester, strings.eventRsvpGoing);
      await tester.ensureVisible(question);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      for (final words in [
        strings.eventSantaQuestionTitle,
        strings.eventSantaQuestionIn,
        strings.eventSantaQuestionOut,
      ]) {
        expect(
          find.descendant(of: question, matching: find.text(words)),
          findsOneWidget,
        );
      }
      // The two answers go one over the other rather than squeeze, so
      // neither label wraps inside its pill: I'm in first, each the full
      // width.
      Finder label(String words) =>
          find.descendant(of: question, matching: find.text(words));
      final joinBox = tester.getRect(label(strings.eventSantaQuestionIn));
      final skipBox = tester.getRect(label(strings.eventSantaQuestionOut));
      expect(skipBox.top, greaterThanOrEqualTo(joinBox.bottom));
      for (final words in [
        strings.eventSantaQuestionIn,
        strings.eventSantaQuestionOut,
      ]) {
        final paragraph = tester.renderObject<RenderParagraph>(label(words));
        final painter = TextPainter(
          text: paragraph.text,
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
        )..layout(maxWidth: paragraph.size.width);
        addTearDown(painter.dispose);
        expect(painter.computeLineMetrics(), hasLength(1), reason: words);
      }
      // Folding it brings back the Secret Santa card, whose "Not this
      // year" chip overflows at this size: a Sprint 3 bug in the shared
      // chip, in the Sprint 16.6 note's known bugs, not this question's.
    });
  });

  testWidgets('with Reduce Motion on the question and the card crossfade '
      'in place at once, with no wait and no slide', (tester) async {
    reduceMotion(tester);
    final santa = _SantaWorld();
    await santa.open(tester);

    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    // No wait: already fading in, at its full height, not risen.
    final words = find.descendant(
      of: question,
      matching: find.text(strings.eventSantaQuestionTitle),
    );
    expect(words, findsOneWidget);
    final full = tester.getSize(question).height;
    final unfold = find
        .ancestor(of: question, matching: find.byType(Unfold))
        .first;
    expect(tester.getSize(unfold).height, closeTo(full, 0.01));
    final rise = tester.widget<Transform>(
      find
          .descendant(
            of: find.descendant(of: question, matching: find.byType(RiseIn)),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(rise.transform.getTranslation().y, 0);

    await tester.pumpAndSettle();
    expect(santaCard, findsNothing);

    await tapQuestion(tester, strings.eventSantaQuestionIn, settle: false);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    // The card is already coming back, with no wait.
    expect(santaCard, findsOneWidget);
    await tester.pumpAndSettle();
    expect(question, findsNothing);
  });
}
