// The event page's motion: Motion 5's "You join Who's coming, counts
// tick" (Pop, durationFast), and the open side of Motion 14 · Card to event
// page, "Title and details rise in, in order (Settle, 60 ms stagger)".
// With Reduce Motion on, nothing moves or scales: the counts and the faces
// crossfade, and the opening page is in place at once. Text never changes
// size.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/coming_faces.dart';
import 'package:rounds/features/event/event_page.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/whos_coming_card.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

/// The counts' tick, under Who's coming.
Finder get countsTick => find.descendant(
  of: onEvent(find.byType(WhosComingCard)),
  matching: find.byType(TickIn),
);

/// The counts' tick as drawn now: its opacity and how far below its place
/// it is.
({double opacity, double drop}) tickOf(WidgetTester tester) {
  final tick = countsTick;
  final opacity = tester
      .widget<Opacity>(
        find.descendant(of: tick, matching: find.byType(Opacity)),
      )
      .opacity;
  final drop = tester
      .widget<Transform>(
        find.descendant(of: tick, matching: find.byType(Transform)),
      )
      .transform
      .getTranslation()
      .y;
  return (opacity: opacity, drop: drop);
}

/// Your face as drawn now: its scale, and how much of its place is open.
({double scale, double open}) yourFaceOf(WidgetTester tester, String name) {
  final face = find.descendant(
    of: onEvent(find.byType(ComingFaces)),
    matching: find.byWidgetPredicate(
      (widget) => widget is AppAvatar && widget.name == name,
    ),
  );
  final scale = tester
      .widget<Transform>(
        find.ancestor(of: face, matching: find.byType(Transform)).first,
      )
      .transform
      .getMaxScaleOnAxis();
  final open = tester
      .widget<Align>(
        find.ancestor(of: face, matching: find.byType(Align)).first,
      )
      .widthFactor!;
  return (scale: scale, open: open);
}

/// The page's blocks that rise as it opens, top to bottom.
List<RiseIn> pageBlocks(WidgetTester tester) => tester
    .widgetList<RiseIn>(
      find.descendant(
        of: onEvent(find.byType(EventPage)),
        matching: find.byType(RiseIn),
      ),
    )
    .toList();

/// Block [index]'s opacity and drop, as drawn now.
({double opacity, double drop}) blockLook(WidgetTester tester, int index) {
  final rise = find
      .descendant(
        of: onEvent(find.byType(EventPage)),
        matching: find.byType(RiseIn),
      )
      .at(index);
  final opacity = tester
      .widget<Opacity>(
        find.descendant(of: rise, matching: find.byType(Opacity)).first,
      )
      .opacity;
  final drop = tester
      .widget<Transform>(
        find.descendant(of: rise, matching: find.byType(Transform)).first,
      )
      .transform
      .getTranslation()
      .y;
  return (opacity: opacity, drop: drop);
}

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Pushes the page over the Events tab, as an event card's container
/// transform opens it.
Future<void> openFromCard(WidgetTester tester, String id) async {
  await tester.tap(tabBarLabel(strings.tabEvents));
  await tester.pumpAndSettle();
  unawaited(
    Navigator.of(tester.element(find.byType(EventsScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => EventScreen(eventId: id, opening: true),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  group('you join Who\'s coming, counts tick', () {
    testWidgets('the counts tick: the new ones rise space-1 into place on '
        'Settle in durationFast', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.answers(id, {jordan: RsvpResponse.going});
      await world.pump(tester);
      await openEvent(tester, id);
      expect(tickOf(tester), (opacity: 1.0, drop: 0.0));

      await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
      await tester.pump();
      expect(counts(2, 0, 5), findsOneWidget);
      expect(counts(1, 0, 6), findsNothing, reason: 'the old ones go at once');
      expect(tickOf(tester), (opacity: 0.0, drop: AppSpacing.space1));
      final size = tester.getSize(counts(2, 0, 5));

      await tester.pump(AppDurations.durationFast ~/ 2);
      final mid = tickOf(tester);
      expect(mid.opacity, inExclusiveRange(0, 1));
      expect(mid.drop, inExclusiveRange(0, AppSpacing.space1));
      expect(tester.getSize(counts(2, 0, 5)), size, reason: 'never resized');

      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(tickOf(tester), (opacity: 1.0, drop: 0.0));
      await tester.pumpAndSettle();
    });

    testWidgets('your face pops in at the front while its place opens, in '
        'durationFast, and goes back out the same way', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.answers(id, {jordan: RsvpResponse.going});
      await world.pump(tester);
      await openEvent(tester, id);
      expect(faces(tester), ['Jordan']);

      await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
      await tester.pump();
      // Its place hasn't opened yet.
      expect(faces(tester), ['Jordan']);

      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(faces(tester), ['Alex', 'Jordan']);
      final mid = yourFaceOf(tester, 'Alex');
      expect(mid.scale, greaterThan(0));
      expect(mid.open, inExclusiveRange(0, 1));

      await tester.pump(AppDurations.durationFast ~/ 2);
      final share =
          (AppSizes.avatarSm - AppAvatarStack.overlapFor(AvatarSize.sm)) /
          AppSizes.avatarSm;
      expect(yourFaceOf(tester, 'Alex'), (scale: 1.0, open: share));
      await tester.pumpAndSettle();

      await tester.tap(onEvent(find.text(strings.eventRsvpMaybe)));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(yourFaceOf(tester, 'Alex').open, inExclusiveRange(0, share));
      await tester.pumpAndSettle();
      expect(faces(tester), ['Jordan']);
    });

    testWidgets('with the phone\'s Reduce Motion on, the counts crossfade '
        'in place over the whole of durationFast', (tester) async {
      reduceMotion(tester);
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      // The phone's own setting: Flutter would cut a normal controller to
      // a twentieth of its length here (decision 24).
      await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
      await tester.pump();
      final tick = countsTick;
      expect(
        find.descendant(of: tick, matching: find.byType(Transform)),
        findsNothing,
      );
      Opacity layerOf(Finder words) => tester.widget<Opacity>(
        find.ancestor(of: words, matching: find.byType(Opacity)).first,
      );
      expect(layerOf(counts(0, 0, 7)).opacity, 1);
      expect(layerOf(counts(1, 0, 6)).opacity, 0);
      expect(
        tester.getTopLeft(counts(1, 0, 6)),
        tester.getTopLeft(counts(0, 0, 7)),
        reason: 'the new counts fade in where the old ones are',
      );

      // Half way, both show, part faded; the old ones aren't read.
      await tester.pump(MotionPlan.fade.duration ~/ 2);
      expect(layerOf(counts(0, 0, 7)).opacity, inExclusiveRange(0, 1));
      expect(layerOf(counts(1, 0, 6)).opacity, inExclusiveRange(0, 1));
      expect(
        find.ancestor(
          of: counts(0, 0, 7),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(of: tick, matching: find.byType(Transform)),
        findsNothing,
      );

      await tester.pump(MotionPlan.fade.duration ~/ 2);
      expect(counts(0, 0, 7), findsNothing);
      expect(counts(1, 0, 6), findsOneWidget);
    });

    testWidgets('with the phone\'s Reduce Motion on, your face fades in at '
        'its full size over durationFast and nothing slides', (tester) async {
      reduceMotion(tester);
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      world.answers(id, {jordan: RsvpResponse.going});
      await world.pump(tester);
      await openEvent(tester, id);

      await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
      await tester.pump();
      final share =
          (AppSizes.avatarSm - AppAvatarStack.overlapFor(AvatarSize.sm)) /
          AppSizes.avatarSm;
      expect(yourFaceOf(tester, 'Alex'), (scale: 1.0, open: share));
      double layer() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.descendant(
                    of: onEvent(find.byType(ComingFaces)),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is AppAvatar && widget.name == 'Alex',
                    ),
                  ),
                  matching: find.byType(Opacity),
                )
                .at(1),
          )
          .opacity;
      expect(layer(), 0, reason: 'the crossfade starts');

      await tester.pump(MotionPlan.fade.duration ~/ 2);
      expect(layer(), inExclusiveRange(0, 1), reason: 'half way');
      expect(yourFaceOf(tester, 'Alex'), (scale: 1.0, open: share));

      await tester.pumpAndSettle();
      expect(faces(tester), ['Alex', 'Jordan']);
      expect(yourFaceOf(tester, 'Alex'), (scale: 1.0, open: share));
      expect(faces(tester), ['Alex', 'Jordan']);
    });
  });

  group('opening from an event card', () {
    testWidgets('the top bar fades in and the title, the details, and Who\'s '
        'coming with the RSVP rise in, in order', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openFromCard(tester, id);

      final blocks = pageBlocks(tester);
      const fast = AppDurations.durationFast;
      expect([for (final block in blocks) block.order], [1, 2, 3]);
      expect(blocks.every((block) => block.play && block.rises), isTrue);
      expect(blocks.every((block) => block.after == fast), isTrue);
      final bar = tester.widget<RiseIn>(
        find.ancestor(
          of: onEvent(find.byType(AppTopBar)),
          matching: find.byType(RiseIn),
        ),
      );
      expect((bar.order, bar.rises, bar.play), (1, false, true));
      for (var i = 0; i < blocks.length; i++) {
        expect(blockLook(tester, i), (opacity: 0.0, drop: AppSpacing.space2));
      }
      final titleSize = tester.getSize(onEvent(find.text('Friendsgiving')));

      // The title is on its way; the details wait their turn.
      const stagger = AppDurations.durationStagger;
      await tester.pump(fast + stagger + fast ~/ 4);
      expect(blockLook(tester, 0).opacity, inExclusiveRange(0, 1));
      expect(blockLook(tester, 1).opacity, 0);
      expect(blockLook(tester, 2).opacity, 0);
      expect(
        tester.getSize(onEvent(find.text('Friendsgiving'))),
        titleSize,
        reason: 'the title rises whole, at its full size',
      );

      await tester.pump(stagger);
      expect(blockLook(tester, 1).opacity, inExclusiveRange(0, 1));
      expect(blockLook(tester, 2).opacity, 0);

      await tester.pumpAndSettle();
      for (var i = 0; i < blocks.length; i++) {
        expect(blockLook(tester, i), (opacity: 1.0, drop: 0.0));
      }
    });

    testWidgets('content that lands late rises as soon as it lands', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      world.events.eventHold = Completer();
      await openFromCard(tester, id);
      await tester.pump(AppDurations.durationBase);

      world.events.eventHold!.complete();
      await tester.pump();
      await tester.pump();
      expect(
        pageBlocks(tester).every((block) => block.after == Duration.zero),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(blockLook(tester, 0), (opacity: 1.0, drop: 0.0));
    });

    testWidgets('opened the usual way, it is in place at once', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);
      expect(pageBlocks(tester).every((block) => !block.play), isTrue);
      for (var i = 0; i < 3; i++) {
        expect(blockLook(tester, i), (opacity: 1.0, drop: 0.0));
      }
    });

    testWidgets('with Reduce Motion on, the page is in place at once', (
      tester,
    ) async {
      reduceMotion(tester);
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openFromCard(tester, id);
      for (var i = 0; i < 3; i++) {
        expect(blockLook(tester, i), (opacity: 1.0, drop: 0.0));
      }
      await tester.pumpAndSettle();
    });
  });
}
