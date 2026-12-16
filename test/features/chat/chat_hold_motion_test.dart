// Motion 38 (hold a message) and Motion 39 (react): the held message lifts
// and the row pops as the menu opens, each reaction after the last; with
// Reduce Motion on nothing lifts or pops, the menu and a new badge only
// fade in over `durationFast`.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_hold_menu.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_badges.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';

import 'chat_hold_kit.dart';

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// The scales the reaction row's pops stand at now: the row's, then each
/// reaction's.
List<double> popsOf(WidgetTester tester) => [
  for (final pop in tester.widgetList<ScaleTransition>(
    find.descendant(
      of: find.byType(ChatReactionRow),
      matching: find.byType(ScaleTransition),
    ),
  ))
    pop.scale.value,
];

void main() {
  testWidgets('the message lifts, the row pops and each reaction follows '
      'the last', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);

    await tester.longPress(bubbleOf(friendsWords));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final pops = popsOf(tester);
    expect(pops, hasLength(ChatReaction.values.length + 1));
    // The first reaction is on its way; the last hasn't started.
    expect(pops[1], greaterThan(0));
    expect(pops.last, 0);

    await tester.pumpAndSettle();
    expect(popsOf(tester), everyElement(1));
    final lift = tester.widget<Transform>(
      find
          .ancestor(
            of: find.descendant(
              of: holdMenu,
              matching: find.text(friendsWords),
            ),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(
      lift.transform.getMaxScaleOnAxis(),
      closeTo(ChatReactionAmounts.liftScale, 0.001),
    );
  });

  testWidgets('with Reduce Motion on, the menu fades in over durationFast, '
      'nothing popping', (tester) async {
    reduceMotion(tester);
    final hold = HoldWorld();
    await hold.open(tester);

    await tester.longPress(bubbleOf(friendsWords));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);

    expect(tester.widget<ChatHoldMenu>(holdMenu).moves, isFalse);
    expect(popsOf(tester), isEmpty);
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: holdMenu, matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(fade.opacity.value, 1);
  });

  testWidgets('with Reduce Motion on, a new badge fades in, never scaled', (
    tester,
  ) async {
    reduceMotion(tester);
    final hold = HoldWorld();
    await hold.open(tester);

    await doubleTap(tester, friendsWords);

    expect(
      find.descendant(
        of: find.byType(ChatReactionBadges),
        matching: find.byType(ScaleTransition),
      ),
      findsNothing,
    );
    expect(badgeOf(friendsWords, ChatReaction.like), findsOneWidget);
  });
}
