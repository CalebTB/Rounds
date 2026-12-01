// A poll's motion: Motion 22 · Poll becomes the event on the host's phone
// (the sheet leaves; "Picking a day" folds away above the title, Settle
// 450 ms; the day line takes the day, 200 ms; the choices give way to
// Who's coming, 60 ms stagger), the plain fast crossfade on a friend's
// phone the next time it loads and with Reduce Motion on; and Motion 5 on
// Can and Can't (the plum fills in under a first answer, the count
// ticks). Text never changes size.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/event/event_page.dart';
import 'package:rounds/features/event/whos_coming_card.dart';
import 'package:rounds/features/poll/poll_day_row.dart';
import 'package:rounds/features/poll/poll_vote_card.dart';

import '../../support/app_harness.dart';
import 'poll_test_kit.dart';

({PollWorld world, String id}) samsPoll(TestPerson me) {
  final world = PollWorld(me);
  final id = world.gameNight();
  world.votes(id, {
    jordan: [false, true, true],
    riley: [true, true, false],
  });
  return (world: world, id: id);
}

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// The Motion 22 rise around Who's coming, or null when there is none.
RiseIn? whosComingRise(WidgetTester tester) {
  final rise = find.ancestor(
    of: onEvent(find.byType(WhosComingCard)),
    matching: find.byType(RiseIn),
  );
  final landed = tester
      .widgetList<RiseIn>(rise)
      .where((each) => each.after == AppDurations.durationFast && each.play);
  return landed.isEmpty ? null : landed.first;
}

/// The chip's fold as drawn now: how much of its height shows.
double chipFold(WidgetTester tester) {
  final chip = onEvent(find.text(strings.pollPickingChip));
  if (chip.evaluate().isEmpty) return 0;
  final unfold = find.ancestor(of: chip, matching: find.byType(Unfold));
  return tester
      .widgetList<Align>(
        find.descendant(of: unfold, matching: find.byType(Align)),
      )
      .first
      .heightFactor!;
}

/// Whether, over the next second, frame by frame, the poll's page and the
/// event's crossfade, two pages at once, with nothing rising.
Future<bool> crossfades(WidgetTester tester) async {
  var both = false;
  for (var i = 0; i < 60; i++) {
    await tester.pump(AppDurations.durationPress ~/ 6);
    if (onEvent(find.byType(EventPage)).evaluate().length == 2) {
      both = true;
      expect(whosComingRise(tester), isNull);
    }
  }
  return both;
}

/// Taps Pick on the leading day and Set the date, and lets the pick land
/// without settling.
Future<void> setTheDate(WidgetTester tester) async {
  final pick = find.widgetWithText(AppButton, strings.pollPick).first;
  await tester.ensureVisible(pick);
  await tester.pumpAndSettle();
  await tester.tap(pick);
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.pollPickConfirm));
  // The sheet starts to leave, the pick lands and the event is read again.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('Motion 22 on the host\'s phone: the page turns into the event '
      'in place, the chip folding, the day ticking in, Who\'s coming and the '
      'RSVP rising a stagger apart', (tester) async {
    final (:world, :id) = samsPoll(sam);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(chipFold(tester), 1);

    await setTheDate(tester);
    // In place: one page, no crossfade.
    expect(onEvent(find.byType(EventPage)), findsOneWidget);
    expect(onEvent(find.text('Sat, Dec 5 · 7 PM')), findsOneWidget);

    final rise = whosComingRise(tester);
    expect(rise, isNotNull);
    expect(rise!.order, 1);
    final rsvpRise = tester
        .widgetList<RiseIn>(
          find.ancestor(
            of: onEvent(find.byType(AppChoice<RsvpResponse>)),
            matching: find.byType(RiseIn),
          ),
        )
        .where((each) => each.after == AppDurations.durationFast && each.play)
        .single;
    expect(rsvpRise.order, 2);

    // Part way through the fold, the chip is still there and closing.
    await tester.pump(AppDurations.durationFast);
    final folding = chipFold(tester);
    expect(folding, greaterThan(0));
    expect(folding, lessThan(1));

    await tester.pumpAndSettle();
    expect(onEvent(find.text(strings.pollPickingChip)), findsNothing);
    expect(onEvent(find.byType(EventPage)), findsOneWidget);
  });

  testWidgets('the choices give way to Who\'s coming in place: the poll\'s '
      'section fades out over Who\'s coming, laid from the top, so the page '
      'never drops to a gap first', (tester) async {
    final (:world, :id) = samsPoll(sam);
    await world.pump(tester);
    await openEvent(tester, id);

    await setTheDate(tester);
    final section = onEvent(find.byType(PollVoteCard));
    expect(section, findsOneWidget);
    expect(onEvent(find.byType(WhosComingCard)), findsOneWidget);
    final top = tester.getTopLeft(section).dy;
    expect(
      tester.getTopLeft(onEvent(find.byType(WhosComingCard))).dy,
      lessThanOrEqualTo(top + 1),
    );

    await tester.pumpAndSettle();
    expect(onEvent(find.byType(PollVoteCard)), findsNothing);
    expect(onEvent(find.byType(WhosComingCard)), findsOneWidget);
  });

  testWidgets('a pick whose read back fails leaves the poll showing, and a '
      'later read swaps with the plain crossfade, not Motion 22', (
    tester,
  ) async {
    final (:world, :id) = samsPoll(sam);
    await world.pump(tester);
    await openEvent(tester, id);

    world.events.eventError = Exception('no connection');
    await setTheDate(tester);
    await tester.pumpAndSettle();
    expect(onEvent(find.text(strings.pollPickingChip)), findsOneWidget);

    world.events.eventError = null;
    // Back to the top, where Pick was scrolled from, so the pull refreshes.
    await tester.fling(
      onEvent(find.byType(Scrollable)).first,
      const Offset(0, 3000),
      3000,
    );
    await tester.pumpAndSettle();
    await pullDown(tester);
    expect(await crossfades(tester), isTrue);
    await tester.pumpAndSettle();
    expect(onEvent(find.text('Sat, Dec 5 · 7 PM')), findsOneWidget);
  });

  testWidgets('on a friend\'s phone the page swaps with the fast crossfade '
      'the next time it loads, with no rise', (tester) async {
    final (:world, :id) = samsPoll(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    // Sam picks on his own phone; Alex pulls down.
    world.events.putPick(id, '$id-day-2');
    await pullDown(tester);
    expect(await crossfades(tester), isTrue);

    await tester.pumpAndSettle();
    expect(onEvent(find.byType(EventPage)), findsOneWidget);
    expect(onEvent(find.text('Sat, Dec 5 · 7 PM')), findsOneWidget);
  });

  testWidgets('with Reduce Motion on the host\'s page crossfades, fast, and '
      'nothing rises or folds', (tester) async {
    reduceMotion(tester);
    final (:world, :id) = samsPoll(sam);
    await world.pump(tester);
    await openEvent(tester, id);

    await setTheDate(tester);
    expect(await crossfades(tester), isTrue);
    await tester.pumpAndSettle();
    expect(onEvent(find.byType(EventPage)), findsOneWidget);
    expect(onEvent(find.text(strings.pollPickingChip)), findsNothing);
  });

  testWidgets('Motion 5 on Can: the plum fills in under a first answer in '
      'durationFast and the count ticks in, its text never scaled', (
    tester,
  ) async {
    final (:world, :id) = samsPoll(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    // Saturday's row, by its day: its count changes as it is answered.
    final row = onEvent(
      find.descendant(
        of: find.byType(PollVoteCard),
        matching: find.byKey(ValueKey('$id-day-2')),
      ),
    );
    expect(tester.widget<PollDayRow>(row).count, '3 of 7 can');
    final can = find.descendant(of: row, matching: find.text(strings.pollCan));
    await tester.ensureVisible(can);
    await tester.pumpAndSettle();
    final track = tester.renderObject<RenderChoiceTrack>(
      find.descendant(of: row, matching: find.byType(ChoiceTrack)),
    );
    final size = tester.getSize(can);
    await tester.tap(can);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 4);
    final ticked = find.descendant(of: row, matching: find.byType(TickIn));
    final opacity = tester
        .widget<Opacity>(
          find.descendant(of: ticked, matching: find.byType(Opacity)),
        )
        .opacity;
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));
    expect(tester.getSize(can), size);

    await tester.pumpAndSettle();
    expect(track.stacked, isFalse);
    expect(choiceOn(tester, '4 of 7 can').picked, isTrue);
    expect(tester.widget<PollDayRow>(row).count, '4 of 7 can');
  });
}
