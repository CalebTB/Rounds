// "Bringing anyone?" under Going (MvpEvent; Motion 5): hidden until you
// pick Going, folded away again for anything else; 0 to plus_ones_max
// (5); each step shows at once and saves with the answer; a failed save
// puts the number back and says so, with Retry; and going with 2 guests
// counts as 3, on the page and on the Events tab's card (Sprint 5's "Done
// when").
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/event_limits.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/bringing_anyone.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

Finder get stepper => onEvent(find.byType(BringingAnyone));

AppStepper stepperOf(WidgetTester tester) =>
    tester.widget<AppStepper>(onEvent(find.byType(AppStepper)));

Finder buttonLabelled(String label) => onEvent(
  find.byWidgetPredicate(
    (widget) => widget is AppIconButton && widget.semanticLabel == label,
  ),
);

Future<void> more(WidgetTester tester) async {
  await tester.tap(buttonLabelled(strings.eventBringingMore));
  await tester.pumpAndSettle();
}

Future<void> fewer(WidgetTester tester) async {
  await tester.tap(buttonLabelled(strings.eventBringingFewer));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('it opens under the choices for Going and folds away for '
      'Maybe', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.text(strings.eventBringingAnyone)), findsNothing);

    await answer(tester, strings.eventRsvpGoing);
    expect(onEvent(find.text(strings.eventBringingAnyone)), findsOneWidget);
    expect(onEvent(find.text(strings.eventBringingJustYou)), findsOneWidget);
    expect(stepperOf(tester).valueLabel, '0');
    expect(
      tester.getTopLeft(stepper).dy,
      greaterThan(
        tester.getBottomLeft(onEvent(find.byType(AppChoice<RsvpResponse>))).dy,
      ),
    );

    await answer(tester, strings.eventRsvpMaybe);
    expect(onEvent(find.text(strings.eventBringingAnyone)), findsNothing);
  });

  testWidgets('it opens on easeSettle over durationBase, growing from '
      'nothing', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final partWay = tester
        .widget<Align>(
          find.ancestor(of: stepper, matching: find.byType(Align)).first,
        )
        .heightFactor!;
    expect(partWay, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('each step shows at once and saves with the answer; minus '
      'stops at 0 and plus at 5', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await answer(tester, strings.eventRsvpGoing);
    expect(stepperOf(tester).onPressedOf(fewer: true), isFalse);

    await more(tester);
    expect(stepperOf(tester).valueLabel, '+1');
    expect(onEvent(find.text('You and 1 guest.')), findsOneWidget);
    expect(world.events.answered.last, (
      eventId: id,
      personId: alex.id,
      response: RsvpResponse.going,
      guests: 1,
    ));
    expect(world.events.guestsTo(id), {alex.id: 1});

    for (var i = 0; i < 4; i++) {
      await more(tester);
    }
    expect(stepperOf(tester).value, 5);
    expect(onEvent(find.text('You and 5 guests.')), findsOneWidget);
    expect(stepperOf(tester).max, 5);
    final sent = world.events.answered.length;
    await tester.tap(buttonLabelled(strings.eventBringingMore));
    await tester.pumpAndSettle();
    expect(world.events.answered, hasLength(sent), reason: 'plus stops at 5');

    await fewer(tester);
    expect(stepperOf(tester).value, 4);
    expect(world.events.guestsTo(id), {alex.id: 4});
  });

  testWidgets('going with 2 guests counts as 3: the page\'s counts and the '
      'faces\' "+N"', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);
    await answer(tester, strings.eventRsvpGoing);
    expect(counts(2, 0, 5), findsOneWidget);

    await more(tester);
    await more(tester);
    expect(counts(4, 0, 5), findsOneWidget);
    expect(faces(tester), ['Alex', 'Jordan']);
    expect(moreFaces(tester), strings.avatarStackMore(2));

    // Maybe instead: no guests, and the server's 0.
    await answer(tester, strings.eventRsvpMaybe);
    expect(counts(1, 1, 5), findsOneWidget);
    expect(world.events.guestsTo(id), isEmpty);

    // Going again starts from just you.
    await answer(tester, strings.eventRsvpGoing);
    expect(stepperOf(tester).value, 0);
  });

  testWidgets('a friend\'s guests count on Home\'s Up next and on the '
      'Events tab\'s card', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.events.putAnswer(id, jordan.id, RsvpResponse.going, guests: 2);
    await world.pump(tester);
    // Up next counts the guests too (Sprint 5).
    expect(
      find.descendant(
        of: find.byType(UpNextCard),
        matching: find.text(strings.eventGoingCount(3)),
      ),
      findsOneWidget,
    );
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(EventsScreen),
        matching: find.textContaining(strings.eventGoingCount(3)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a step that doesn\'t save goes back and says so; Retry sends '
      'the same number again', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await answer(tester, strings.eventRsvpGoing);
    await more(tester);
    expect(stepperOf(tester).value, 1);

    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    await more(tester);
    expect(stepperOf(tester).value, 1, reason: 'back to the one saved');
    expect(find.text(strings.eventBringingFailed), findsOneWidget);

    world.events.answerFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(stepperOf(tester).value, 2);
    expect(world.events.guestsTo(id), {alex.id: 2});
  });

  testWidgets('the server refusing a number past its limit puts it back', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.events.limits = const EventLimits(
      title: 60,
      placeName: 60,
      address: 200,
      note: 500,
      repeatEveryMax: 12,
      plusOnesMax: 1,
    );
    await world.pump(tester);
    await openEvent(tester, id);
    await answer(tester, strings.eventRsvpGoing);
    await more(tester);
    // The phone's limit says 5; the server's is 1 here.
    await more(tester);
    expect(stepperOf(tester).value, 1);
    expect(find.text(strings.eventBringingFailed), findsOneWidget);
  });
}

extension on AppStepper {
  /// Whether the minus ([fewer]) or plus button can be pressed.
  bool onPressedOf({required bool fewer}) =>
      fewer ? value > min : max == null || value < max!;
}
