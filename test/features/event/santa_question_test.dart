// Sprint 16.6, decisions 8 and 9: "Join Secret Santa?" inside the event
// page's RSVP card. Once you've answered the RSVP, whatever the answer, it
// shows under the three answers and stays, changeable there until names
// are drawn: someone who can't come can still be in the swap. The Secret
// Santa card sits above Who's coming and shows once you're in, and always
// to the host; to anyone else it isn't there.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_tick_label.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/santa_event_card.dart';
import 'package:rounds/features/event/santa_question.dart';
import 'package:rounds/features/event/whos_coming_card.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';

import '../../support/app_harness.dart';
import '../../support/fake_santa_repository.dart';
import '../../support/real_font.dart';
import 'event_test_kit.dart';

/// Friendsgiving with Secret Santa on, Alex signed in: a $30 limit, and
/// Sam and Jordan in. Jordan runs it, unless [alexHosts].
class _SantaWorld {
  _SantaWorld({SantaAnswer? mine, bool drawn = false, bool alexHosts = false})
    : world = EventWorld(alex) {
    id = world.friendsgiving(secretSanta: true);
    santa =
        FakeSantaRepository(
            caller: () => world.auth.current?.id,
            eventId: id,
            groupId: world.groupId,
            hostId: alexHosts ? alex.id : jordan.id,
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
Finder get whosComing => onEvent(find.byType(WhosComingCard));
Finder get bringingAnyone => onEvent(find.text(strings.eventBringingAnyone));

/// The answer the question shows picked.
SantaAnswer? pickedInQuestion(WidgetTester tester) => tester
    .widget<AppChoice<SantaAnswer>>(
      find.descendant(
        of: question,
        matching: find.byType(AppChoice<SantaAnswer>),
      ),
    )
    .picked;

/// Taps the question's [label], scrolled into view, and lets it settle.
Future<void> tapQuestion(WidgetTester tester, String label) async {
  final option = find.descendant(of: question, matching: find.text(label));
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

/// The Secret Santa card's chip saying [words].
Finder cardSays(String words) =>
    find.descendant(of: santaCard, matching: find.text(words));

void main() {
  testWidgets('before you answer the RSVP there is no question, and no '
      'Secret Santa card while you aren\'t in', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    expect(rsvp(tester).picked, isNull);
    expect(question, findsNothing);
    expect(santaCard, findsNothing);
  });

  for (final label in [
    strings.eventRsvpGoing,
    strings.eventRsvpMaybe,
    strings.eventRsvpCantGo,
  ]) {
    testWidgets('$label asks "Join Secret Santa?", nothing picked, with the '
        'limit and who\'s in', (tester) async {
      final santa = _SantaWorld();
      await santa.open(tester);
      await answer(tester, label);

      expect(question, findsOneWidget);
      expect(
        find.descendant(
          of: question,
          matching: find.text(strings.eventSantaQuestionTitle),
        ),
        findsOneWidget,
      );
      expect(find.text(strings.eventSantaQuestionLine(30, 2)), findsOneWidget);
      expect(pickedInQuestion(tester), isNull);
      expect(santaCard, findsNothing);
      // "Bringing anyone?" stays with Going alone, as before.
      expect(
        bringingAnyone,
        label == strings.eventRsvpGoing ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('I\'m in saves joined, stays ticked in the question, and the '
      'card arrives above Who\'s coming saying You\'re in, one more in', (
    tester,
  ) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpCantGo);
    await tapQuestion(tester, strings.eventSantaQuestionIn);

    expect(santa.santa.answered.single.answer, SantaAnswer.joined);
    expect(question, findsOneWidget);
    expect(pickedInQuestion(tester), SantaAnswer.joined);
    expect(cardSays(strings.eventSantaYoureIn), findsOneWidget);
    expect(
      find.text(strings.eventSantaSummaryOpenWithLimit(30, 3)),
      findsOneWidget,
    );
    expect(
      tester.getRect(santaCard).bottom,
      lessThan(tester.getRect(whosComing).top),
    );
    expect(rsvp(tester).picked, RsvpResponse.no);
  });

  testWidgets('Not this year after I\'m in folds the card away; the '
      'question stays, saying Not this year, and can change again', (
    tester,
  ) async {
    final santa = _SantaWorld(mine: SantaAnswer.joined);
    await santa.open(tester);
    expect(santaCard, findsOneWidget);
    await answer(tester, strings.eventRsvpGoing);
    expect(pickedInQuestion(tester), SantaAnswer.joined);

    await tapQuestion(tester, strings.eventSantaQuestionOut);
    expect(santa.santa.answered.last.answer, SantaAnswer.notThisYear);
    expect(pickedInQuestion(tester), SantaAnswer.notThisYear);
    expect(santaCard, findsNothing);

    // Changing the RSVP keeps it.
    await answer(tester, strings.eventRsvpMaybe);
    expect(pickedInQuestion(tester), SantaAnswer.notThisYear);
  });

  testWidgets('your answer has a check before its words (MvpSantaIn)', (
    tester,
  ) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    Finder checkBy(String words) => find.descendant(
      of: find.ancestor(
        of: find.descendant(of: question, matching: find.text(words)),
        matching: find.byType(ChoiceTickLabel),
      ),
      matching: find.byType(AppIcon),
    );
    expect(checkBy(strings.eventSantaQuestionIn), findsNothing);
    expect(checkBy(strings.eventSantaQuestionOut), findsNothing);

    await tapQuestion(tester, strings.eventSantaQuestionIn);
    expect(checkBy(strings.eventSantaQuestionIn), findsOneWidget);
    expect(checkBy(strings.eventSantaQuestionOut), findsNothing);

    await tapQuestion(tester, strings.eventSantaQuestionOut);
    expect(checkBy(strings.eventSantaQuestionIn), findsNothing);
    expect(checkBy(strings.eventSantaQuestionOut), findsOneWidget);
  });

  testWidgets('an answer that comes after the draw says names are drawn, '
      'with no connection problem, and the question goes', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    final option = find.descendant(
      of: question,
      matching: find.text(strings.eventSantaQuestionIn),
    );
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    // The host draws while Alex is deciding.
    santa.santa.drawnAt = DateTime.utc(2026, 12, 10, 20);
    await tester.tap(option);
    // Short of the confirm toast's own time, which a settle would outrun.
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 2);

    expect(find.text(strings.santaAnswerFailed), findsNothing);
    expect(find.text(strings.toastRetry), findsNothing);
    expect(find.text(strings.santaAnswerJustDrawn), findsOneWidget);
    expect(santa.santa.answers, isNot(contains(alex.id)));
  });

  testWidgets('picked, I\'m in is green and Not this year red (Caleb, '
      'Dec 8); unpicked, both are plain', (tester) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    const colors = AppColors.light;
    Color? inkOf(String words) => tester
        .widget<Text>(find.descendant(of: question, matching: find.text(words)))
        .style
        ?.color;
    Color pill() => tester
        .widget<ChoiceTrack>(
          find.descendant(of: question, matching: find.byType(ChoiceTrack)),
        )
        .pillColor;

    await tapQuestion(tester, strings.eventSantaQuestionIn);
    expect(pill(), colors.mint);
    expect(inkOf(strings.eventSantaQuestionIn), colors.onMint);
    expect(inkOf(strings.eventSantaQuestionOut), colors.text);

    await tapQuestion(tester, strings.eventSantaQuestionOut);
    expect(pill(), colors.danger);
    expect(inkOf(strings.eventSantaQuestionOut), colors.onDanger);
    expect(inkOf(strings.eventSantaQuestionIn), colors.text);

    // The RSVP's own pick stays plum.
    expect(
      tester
          .widget<ChoiceTrack>(
            find
                .descendant(
                  of: onEvent(find.byType(AppChoice<RsvpResponse>)),
                  matching: find.byType(ChoiceTrack),
                )
                .first,
          )
          .pillColor,
      colors.plum,
    );
  });

  testWidgets('the host sees the card even before they\'re in', (tester) async {
    final santa = _SantaWorld(alexHosts: true);
    await santa.open(tester);
    expect(santaCard, findsOneWidget);
    expect(cardSays(strings.eventSantaAsk), findsOneWidget);
  });

  testWidgets('once names are drawn there is no question; the card shows '
      'to those who were in', (tester) async {
    final santa = _SantaWorld(mine: SantaAnswer.joined, drawn: true);
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    expect(question, findsNothing);
    expect(cardSays(strings.eventSantaDrawn), findsOneWidget);
  });

  testWidgets('once names are drawn, someone who wasn\'t in sees no card', (
    tester,
  ) async {
    final santa = _SantaWorld(drawn: true);
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    expect(question, findsNothing);
    expect(santaCard, findsNothing);
  });

  testWidgets('a Santa save that fails goes back and says so, with Retry', (
    tester,
  ) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    await answer(tester, strings.eventRsvpGoing);
    santa.santa.answerFailure = const SantaFailure(SantaProblem.unreachable);
    await tapQuestion(tester, strings.eventSantaQuestionIn);

    expect(find.text(strings.santaAnswerFailed).hitTestable(), findsOneWidget);
    expect(pickedInQuestion(tester), isNull);
    expect(santaCard, findsNothing);

    santa.santa.answerFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(pickedInQuestion(tester), SantaAnswer.joined);
    expect(cardSays(strings.eventSantaYoureIn), findsOneWidget);
  });

  testWidgets('an RSVP that doesn\'t save takes the question away with it', (
    tester,
  ) async {
    final santa = _SantaWorld();
    await santa.open(tester);
    santa.world.events.answerFailure = const EventsFailure(
      EventsProblem.unreachable,
    );
    await answer(tester, strings.eventRsvpMaybe);

    expect(rsvp(tester).picked, isNull);
    expect(question, findsNothing);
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
        strings.eventSantaQuestionLine(30, 2),
        strings.eventSantaQuestionIn,
        strings.eventSantaQuestionOut,
      ]) {
        expect(
          find.descendant(of: question, matching: find.text(words)),
          findsOneWidget,
        );
      }
    });
  });

  group('the Secret Santa card at real widths', () {
    setUpAll(() async {
      await loadRoboto();
      await loadRobotoAsIphoneFont();
    });

    testWidgets('the host who said Not this year sees the whole chip on '
        'the smallest phone at the largest text (16.7)', (tester) async {
      final santa = _SantaWorld(mine: SantaAnswer.notThisYear, alexHosts: true);
      await santa.open(
        tester,
        phone: smallestPhone,
        textScale: largestTextScale,
      );
      await tester.ensureVisible(santaCard);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(cardSays(strings.eventSantaNotThisYear), findsOneWidget);
    });
  });

  testWidgets('with Reduce Motion on the question comes in place at once, '
      'at its full height', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final santa = _SantaWorld();
    await santa.open(tester);

    await tester.tap(onEvent(find.text(strings.eventRsvpMaybe)));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(question, findsOneWidget);
    final full = tester.getSize(question).height;
    final unfold = find
        .ancestor(of: question, matching: find.byType(HeldUnfold))
        .first;
    expect(tester.getSize(unfold).height, closeTo(full, 0.01));
    await tester.pumpAndSettle();
  });
}
