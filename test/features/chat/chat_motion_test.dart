// Motion 21 · Send a message: Send fills plum with a fade; your bubble
// rises out of the box in durationFast on Settle while its room opens in
// durationBase, so the thread slides up; a friend's message arrives the
// same way; "Waiting to send" gives way to the time with a fade. With
// Reduce Motion on nothing moves or grows: everything is the fast
// crossfade. Text never changes size.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_arrival.dart';
import 'package:rounds/features/chat/chat_send_button.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import 'chat_test_kit.dart';

/// How a row is drawn as it comes in: its opacity, how far below its place
/// it is, and how much of its room it has.
({double opacity, double drop, double room}) lookOf(
  WidgetTester tester,
  String text,
) {
  final arrival = find
      .ancestor(of: inChat(find.text(text)), matching: find.byType(ChatArrival))
      .first;
  Finder inside(Type type) =>
      find.descendant(of: arrival, matching: find.byType(type)).first;
  final opacity = tester.widget<Opacity>(inside(Opacity)).opacity;
  final drop = tester
      .widget<Transform>(inside(Transform))
      .transform
      .getTranslation()
      .y;
  final room = tester.widget<Align>(inside(Align)).heightFactor ?? 1;
  return (opacity: opacity, drop: drop, room: room);
}

/// No row's text is scaled on its way in.
void expectNoScale(WidgetTester tester) {
  for (final transform in tester.widgetList<Transform>(
    inChat(
      find.descendant(
        of: find.byType(ChatArrival),
        matching: find.byType(Transform),
      ),
    ),
  )) {
    final matrix = transform.transform;
    expect(matrix.getMaxScaleOnAxis(), 1);
  }
}

Color sendGround(WidgetTester tester) =>
    (tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: inChat(find.byType(ChatSendButton)),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration)
        .color!;

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('Send fills plum with a fade once there is a draft', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    expect(sendGround(tester), AppColors.light.fill);

    await tester.enterText(inChat(find.byType(EditableText)), 'Hi');
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final half = sendGround(tester);
    expect(half, isNot(AppColors.light.fill));
    expect(half, isNot(AppColors.light.plum));
    await tester.pumpAndSettle();
    expect(sendGround(tester), AppColors.light.plum);
  });

  testWidgets('your bubble rises out of the box while the thread slides up', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open', central(11, 28, 11));
    await world.open(tester, id);

    await type(tester, 'On my way');
    await tapSend(tester, settle: false);
    await tester.pump(AppDurations.durationFast ~/ 2);
    final rising = lookOf(tester, 'On my way');
    expect(rising.opacity, inExclusiveRange(0, 1));
    expect(rising.drop, inExclusiveRange(0, AppSpacing.space2));
    expect(rising.room, inExclusiveRange(0, 1));
    expectNoScale(tester);

    await tester.pump(AppDurations.durationFast ~/ 2);
    final risen = lookOf(tester, 'On my way');
    expect(risen.opacity, 1);
    expect(risen.drop, 0);
    expect(risen.room, lessThan(1), reason: 'the room opens in durationBase');

    await tester.pumpAndSettle();
    expect(lookOf(tester, 'On my way').room, 1);
    expect(inChat(find.text('On my way')).hitTestable(), findsOneWidget);
    // What was there when the chat opened never moved.
    expect(lookOf(tester, 'Door’s open'), (opacity: 1.0, drop: 0.0, room: 1.0));
  });

  testWidgets('a friend\'s message arrives the same way', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open', central(11, 28, 11));
    await world.open(tester, id);

    world.say(id, riley, 'Leaving now.', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final rising = lookOf(tester, 'Leaving now.');
    expect(rising.opacity, inExclusiveRange(0, 1));
    expect(rising.drop, greaterThan(0));
    await tester.pumpAndSettle();
    expect(lookOf(tester, 'Leaving now.'), (
      opacity: 1.0,
      drop: 0.0,
      room: 1.0,
    ));
  });

  testWidgets('"Waiting to send" gives way to the time with a fade', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    world.online.online = false;
    final id = world.friendsgiving();
    await world.open(tester, id);
    await type(tester, 'I’ll bring ice.');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);

    world.online.online = true;
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(
      paintedOpacity(tester, inChat(find.text(strings.chatWaiting))),
      inExclusiveRange(0, 1),
    );
    expect(
      paintedOpacity(tester, inChat(find.text('12 PM'))),
      inExclusiveRange(0, 1),
    );
    await tester.pumpAndSettle();
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    expect(paintedOpacity(tester, inChat(find.text('12 PM'))), 1);
  });

  testWidgets('with Reduce Motion on, nothing rises or grows: it fades in '
      'over durationFast', (tester) async {
    reduceMotion(tester);
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open', central(11, 28, 11));
    await world.open(tester, id);

    await type(tester, 'On my way');
    await tapSend(tester, settle: false);
    await tester.pump(AppDurations.durationFast ~/ 2);
    final fading = lookOf(tester, 'On my way');
    expect(fading.opacity, inExclusiveRange(0, 1));
    expect(fading.drop, 0);
    expect(fading.room, 1);
    expectNoScale(tester);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(lookOf(tester, 'On my way').opacity, 1);

    world.say(id, riley, 'Leaving now.', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final arriving = lookOf(tester, 'Leaving now.');
    expect(arriving.drop, 0);
    expect(arriving.room, 1);
    expect(arriving.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });
}
