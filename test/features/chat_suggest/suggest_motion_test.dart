// Chat piece 6, Part A · Motion 44 (A suggestion appears) and Done when 7
// for the chips: once the message has sent, the chips wait `durationFast`
// for it to settle, their row opens over `durationBase` and they rise;
// Not now fades them; Reduce Motion crossfades. They fit on the smallest
// and largest phones at the largest text size.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

import '../../support/app_harness.dart';
import '../chat/chat_motion_test.dart' show reduceMotion;
import '../chat/chat_test_kit.dart';
import 'suggest_kit.dart';

/// How opaque [finder] shows: the product of the opacities above it.
double _shown(WidgetTester tester, Finder finder) {
  var opacity = 1.0;
  for (final widget in tester.widgetList<Opacity>(
    find.ancestor(of: finder, matching: find.byType(Opacity)),
  )) {
    opacity *= widget.opacity;
  }
  for (final widget in tester.widgetList<FadeTransition>(
    find.ancestor(of: finder, matching: find.byType(FadeTransition)),
  )) {
    opacity *= widget.opacity.value;
  }
  return opacity;
}

/// Sends [text] and lets it land, without waiting for the chips.
Future<void> _land(WidgetTester tester, ChatWorld world, String text) async {
  final hold = world.chat.hold = Completer();
  await type(tester, text);
  await tapSend(tester, settle: false);
  await tester.pump();
  world.chat.hold = null;
  hold.complete();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the chip waits for the message to settle, its row opens, '
      'then it rises; Not now fades it', (tester) async {
    final world = ChatWorld(sam);
    final id = friendsgivingWithBring(world);
    await openWithStarts(tester, world, id, FakeSuggestStarts());
    await _land(tester, world, 'I’ll bring chips');

    // Settling: nothing yet.
    expect(chip(strings.chatPlanBring), findsNothing);
    await tester.pump(AppDurations.durationFast);
    await tester.pump(AppDurations.durationBase ~/ 2);
    // The row is opening; the chip hasn't risen yet.
    expect(chip(strings.chatPlanBring), findsOneWidget);
    expect(_shown(tester, chip(strings.chatPlanBring)), 0);

    await tester.pump(AppDurations.durationBase ~/ 2);
    await tester.pump(AppDurations.durationFast ~/ 2);
    final rising = tester.getTopLeft(chip(strings.chatPlanBring)).dy;
    await tester.pumpAndSettle();
    expect(_shown(tester, chip(strings.chatPlanBring)), 1);
    expect(tester.getTopLeft(chip(strings.chatPlanBring)).dy, lessThan(rising));

    await tester.tap(notNow());
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final fading = _shown(tester, chip(strings.chatPlanBring));
    expect(fading, greaterThan(0));
    expect(fading, lessThan(1));
    await tester.pumpAndSettle();
    expect(chip(strings.chatPlanBring), findsNothing);
  });

  testWidgets('with Reduce Motion the chip crossfades in place', (
    tester,
  ) async {
    reduceMotion(tester);
    final world = ChatWorld(sam);
    final id = friendsgivingWithBring(world);
    await openWithStarts(tester, world, id, FakeSuggestStarts());
    await _land(tester, world, 'I’ll bring chips');

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(chip(strings.chatPlanBring), findsOneWidget);
    final at = tester.getTopLeft(chip(strings.chatPlanBring));
    final fading = _shown(tester, chip(strings.chatPlanBring));
    expect(fading, greaterThan(0));
    expect(fading, lessThan(1));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(chip(strings.chatPlanBring)), at);
    expect(_shown(tester, chip(strings.chatPlanBring)), 1);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('two chips fit on the ${phone.name} at the largest text', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = friendsgivingWithBring(world);
      await openWithStarts(
        tester,
        world,
        id,
        FakeSuggestStarts(),
        phone: phone,
        textScale: largestTextScale,
      );
      await send(
        tester,
        world,
        'Grabbed ice and drinks, \$40. I’ll bring chips too',
      );
      expect(tester.takeException(), isNull);
      for (final target in [
        chip(strings.chatPlanSplit),
        chip(strings.chatPlanBring),
        notNow(),
      ]) {
        expect(target, findsOneWidget);
        final rect = tester.getRect(target);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(phone.size.width));
      }
    });
  }
}
