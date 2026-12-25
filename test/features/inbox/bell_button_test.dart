// The bell on Home (MvpHome's header, Motion 9): first of the three icon
// buttons; "Notifications" with no dot while nothing is new, the coral dot
// and "Notifications, 3 new" while something is; the count read on Home's
// load and pull down, when the app comes back to the front, and on each
// push that arrives; a push rings the bell once on Glide and pops the dot
// on after a wait; with Reduce Motion the bell stays still and the dot
// fades in.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/new_dot.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/new_event_button.dart';
import 'package:rounds/features/inbox/bell_button.dart';
import 'package:rounds/features/tour/tour_anchor.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// The innermost [Transform] around [finder] in the bell.
Matrix4 transformAround(WidgetTester tester, Finder finder) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.descendant(of: bell, matching: finder),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform;

/// How far the bell's icon is turned, in degrees.
double bellTurn(WidgetTester tester) {
  final m = transformAround(tester, find.byType(AppIcon));
  return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
}

/// How big the dot is drawn.
double dotScale(WidgetTester tester) =>
    transformAround(tester, find.byType(NewDot)).entry(0, 0);

/// How see-through the dot is.
double dotOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.descendant(of: bell, matching: find.byType(NewDot)),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

/// A push arrives about a row the server has just written, and reaches
/// the bell: through the push service's stream, then the provider, a frame
/// each.
Future<void> arrive(
  WidgetTester tester,
  InboxWorld world, {
  String id = 'arrived',
  String eventId = 'holiday-party',
}) async {
  final row = inboxRow(id: id, eventId: eventId, ago: Duration.zero);
  world.inbox.items.add(row);
  world.pushes.arrive(row.target, notificationId: id);
  await tester.pump();
  await tester.pump();
}

/// Three rows Alex hasn't seen.
InboxWorld threeNew() => InboxWorld(
  items: [
    inboxRow(id: 'a'),
    inboxRow(id: 'b', ago: const Duration(hours: 3)),
    inboxRow(id: 'c', ago: const Duration(days: 1)),
  ],
);

void main() {
  testWidgets('first of the top bar\'s three: the bell, the "+" and your '
      'avatar; with nothing new, no dot and "Notifications"', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);

    final actions = tester
        .widget<AppTopBar>(find.byType(AppTopBar))
        .actions
        // Home's bell and "+" are wrapped for the tour (tour-1, Part D),
        // which draws nothing of its own: the control is its child.
        .map(
          (widget) =>
              (widget is TourAnchor ? widget.child : widget).runtimeType,
        )
        .toList();
    expect(actions, [BellButton, NewEventButton, AccountButton]);
    expect(bellButton(tester).icon, AppIcons.bell);
    expect(bellButton(tester).showDot, isFalse);
    expect(find.bySemanticsLabel(strings.inboxBell), findsOneWidget);
    expect(
      find.descendant(of: bell, matching: find.byType(NewDot)),
      findsNothing,
    );
  });

  testWidgets('with three new: the coral dot and "Notifications, 3 new"', (
    tester,
  ) async {
    final world = threeNew();
    await world.pump(tester);

    expect(bellButton(tester).showDot, isTrue);
    expect(find.bySemanticsLabel(strings.inboxBellNew(3)), findsOneWidget);
    expect(strings.inboxBellNew(3), 'Notifications, 3 new');
    final dot = tester.widget<NewDot>(
      find.descendant(of: bell, matching: find.byType(NewDot)),
    );
    expect(dot.ring, AppColors.light.bg);
    // At rest: no ring, the dot full size.
    expect(bellTurn(tester), 0);
    expect(dotScale(tester), 1);
  });

  testWidgets('tapping it opens Notifications inside Home', (tester) async {
    final world = threeNew();
    await world.pump(tester);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.notifications);
  });

  testWidgets('the count is read on Home\'s load, its pull down, and when '
      'the app comes back to the front', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);
    expect(world.inbox.counts, 1);

    world.inbox.items.add(inboxRow(id: 'pulled'));
    await tester.fling(
      find.text(strings.tabHome).first,
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(world.inbox.counts, 2);
    expect(bellButton(tester).showDot, isTrue);

    world.inbox.items.add(inboxRow(id: 'away'));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(world.inbox.counts, 3);
    expect(find.bySemanticsLabel(strings.inboxBellNew(2)), findsOneWidget);
  });

  testWidgets('a push rings the bell once on Glide and pops the dot on '
      'after a wait (Motion 9)', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);
    expect(bellButton(tester).showDot, isFalse);

    await arrive(tester, world);

    // The dot is there at once, waiting to pop.
    expect(bellButton(tester).showDot, isTrue);
    expect(dotScale(tester), 0);

    final slow = AppDurations.durationSlow;
    await tester.pump(slow * 0.1);
    expect(bellTurn(tester), closeTo(16, 0.5), reason: 'nRingA at 10%');
    await tester.pump(slow * 0.15);
    expect(bellTurn(tester), closeTo(-14, 0.5), reason: 'nRingA at 25%');
    // The dot waits durationFast, then pops in durationFast.
    final fast = AppDurations.durationFast;
    expect(dotScale(tester), 0, reason: 'still waiting at 175 ms');
    await tester.pump(fast + fast ~/ 2 - slow * 0.25);
    expect(dotScale(tester), greaterThan(0), reason: 'popping');
    await tester.pump(fast ~/ 2);
    expect(dotScale(tester), closeTo(1, 0.01), reason: 'popped');

    await tester.pump(slow);
    expect(bellTurn(tester), 0, reason: 'once, then still');
    expect(world.inbox.counts, 2, reason: 'the count reads again');
    expect(find.bySemanticsLabel(strings.inboxBellNew(1)), findsOneWidget);
  });

  testWidgets('a chat message\'s push gives the dot only: the bell never '
      'rings (MotionNav)', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);

    world.inbox.items.add(
      inboxRow(id: 'chat', eventId: 'holiday-party', ago: Duration.zero),
    );
    world.pushes.arrive(
      const PushTarget(kind: PushKind.chatMessage, eventId: 'holiday-party'),
      notificationId: 'chat',
    );
    await tester.pump();
    await tester.pump();

    expect(bellButton(tester).showDot, isTrue);
    expect(bellTurn(tester), 0);
    // The dot still waits durationFast, then pops in durationFast.
    final fast = AppDurations.durationFast;
    await tester.pump(fast + fast ~/ 2);
    expect(bellTurn(tester), 0, reason: 'no swing');
    expect(dotScale(tester), greaterThan(0), reason: 'popping');
    await tester.pump(fast ~/ 2);
    expect(dotScale(tester), closeTo(1, 0.01), reason: 'popped');
    await tester.pump(AppDurations.durationSlow);
    expect(bellTurn(tester), 0, reason: 'still at rest');
  });

  testWidgets('the dot reaches past full size at the peak of its pop', (
    tester,
  ) async {
    final world = InboxWorld();
    await world.pump(tester);
    await arrive(tester, world);
    final fast = AppDurations.durationFast;
    // The wait, then 60% of the pop.
    await tester.pump(fast + fast * MotionAmounts.bellDotPopPeakAt);
    expect(dotScale(tester), greaterThan(1.2));
    await tester.pumpAndSettle();
    expect(dotScale(tester), 1);
  });

  testWidgets('a second push while the dot is on rings the bell again but '
      'doesn\'t replay the dot\'s pop: it stays full size', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);
    await arrive(tester, world);
    await tester.pumpAndSettle();
    expect(bellButton(tester).showDot, isTrue);
    expect(bellTurn(tester), 0);
    expect(dotScale(tester), 1);

    // Another push, about another plan.
    await arrive(tester, world, id: 'next', eventId: 'game-night');

    final slow = AppDurations.durationSlow;
    final fast = AppDurations.durationFast;
    expect(dotScale(tester), 1, reason: 'no pop from nothing');
    await tester.pump(slow * 0.1);
    expect(bellTurn(tester), closeTo(16, 0.5), reason: 'rings again');
    expect(dotScale(tester), 1);
    // Through where a pop would wait, peak and land, and the rest of the
    // ring, the dot never moves.
    for (final step in [
      fast - slow * 0.1,
      fast * MotionAmounts.bellDotPopPeakAt,
      fast,
      slow,
    ]) {
      await tester.pump(step);
      expect(dotScale(tester), 1);
      expect(bellButton(tester).showDot, isTrue);
    }
    expect(bellTurn(tester), 0, reason: 'once, then still');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(strings.inboxBellNew(2)), findsOneWidget);
  });

  testWidgets('two alike pushes about the same plan, one after the other, '
      'each ring the bell', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);
    await arrive(tester, world, id: 'first');
    await tester.pumpAndSettle();
    expect(bellTurn(tester), 0);

    // The same kind, plan and words: only its row differs.
    await arrive(tester, world, id: 'second');
    await tester.pump(AppDurations.durationSlow * 0.1);
    expect(bellTurn(tester), closeTo(16, 0.5), reason: 'rings again');
    await tester.pumpAndSettle();
    expect(bellTurn(tester), 0);
  });

  testWidgets('the bell\'s dot and a row\'s New dot are the boards\' sizes', (
    tester,
  ) async {
    // MvpHome draws the bell's at `space-2` + 1, MvpInbox a face's at
    // `space-2` + 2; the tab bar's stays `space-2`.
    expect(ComponentAmounts.bellDot, AppSpacing.space2 + 1);
    expect(ComponentAmounts.inboxNewDot, AppSpacing.space2 + 2);

    final world = threeNew();
    await world.pump(tester);
    final bellDot = find.descendant(of: bell, matching: find.byType(NewDot));
    expect(tester.widget<NewDot>(bellDot).size, ComponentAmounts.bellDot);
    expect(
      tester.getSize(bellDot),
      const Size.square(ComponentAmounts.bellDot),
    );

    await openInbox(tester);
    final rowDots = onInbox(find.byType(NewDot));
    expect(rowDots, findsNWidgets(3));
    for (final dot in rowDots.evaluate()) {
      expect((dot.widget as NewDot).size, ComponentAmounts.inboxNewDot);
      expect(dot.size, const Size.square(ComponentAmounts.inboxNewDot));
    }
  });

  testWidgets('with Reduce Motion on, the bell stays still and the dot fades '
      'in over durationFast', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = InboxWorld();
    await world.pump(tester);

    await arrive(tester, world);
    expect(dotOpacity(tester), 0);

    final fast = AppDurations.durationFast;
    for (var i = 0; i < 4; i++) {
      await tester.pump(fast ~/ 4);
      expect(bellTurn(tester), 0, reason: 'nothing turns');
      expect(
        find.ancestor(
          of: find.descendant(of: bell, matching: find.byType(NewDot)),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Transform &&
                widget.transform.entry(0, 0) != 1 &&
                widget.transform.entry(0, 0) != 0.95,
          ),
        ),
        findsNothing,
        reason: 'nothing scales',
      );
    }
    expect(dotOpacity(tester), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('back from Notifications the dot has gone', (tester) async {
    final world = threeNew();
    await world.pump(tester);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(world.inbox.marks, 1);

    GoRouter.of(tester.element(find.byType(AppTabBar))).pop();
    await tester.pumpAndSettle();
    expect(bellButton(tester).showDot, isFalse);
    expect(find.bySemanticsLabel(strings.inboxBell), findsOneWidget);
  });
}
