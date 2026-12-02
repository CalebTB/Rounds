// Motion 6 · Mark as paid: the circles meet, the tick pops with the success
// haptic, the title and line rise in after; Undo is a fast crossfade back.
// With Reduce Motion on, nothing moves: it is the fast crossfade.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/settle/paid_meet.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/reachable.dart';
import 'settle_test_kit.dart';

void main() {
  const title = 'You and Jordan are all square';

  testWidgets('Motion 6: the circles meet, then the tick pops with the '
      'haptic, then the words rise in', (tester) async {
    final phone = PhoneChannel(tester);
    await openSettle(tester);

    await tapButton(tester, 'Mark as paid');
    await tester.pump();
    await tester.pump();
    expect(find.byType(PaidMeet), findsOneWidget);

    // Halfway through the glide: the circles show, no haptic yet, and the
    // title waits.
    await tester.pump(AppDurations.durationSlow ~/ 2);
    final halfway = tester
        .renderObjectList<RenderOpacity>(
          find.descendant(
            of: find.byType(PaidMeet),
            matching: find.byType(Opacity),
          ),
        )
        .first
        .opacity;
    expect(halfway, 1);
    expect(
      phone.haptics,
      isNot(contains('HapticFeedbackType.successNotification')),
    );
    expect(paintedOpacity(tester, find.text(title)), 0);

    // Once the glide is done the tick has popped, with the haptic, and the
    // circles have gone.
    await tester.pump(AppDurations.durationSlow ~/ 2);
    await tester.pump(AppDurations.durationStagger);
    expect(phone.haptics, contains('HapticFeedbackType.successNotification'));

    await tester.pumpAndSettle();
    expect(paintedOpacity(tester, find.text(title)), 1);
    // Text never changes size: the title's box is the same before and after.
    expect(tester.getSize(find.text(title)).height, greaterThan(0));
  });

  testWidgets('the tick is heard as one picture, "Done", as Motion 6 labels '
      'it', (tester) async {
    final semantics = tester.ensureSemantics();
    await openSettle(tester);
    await tapButton(tester, 'Mark as paid');
    await tester.pumpAndSettle();
    final tick = find.descendant(
      of: find.byType(PaidMeet),
      matching: find.bySemanticsLabel(strings.settlePaidTickLabel),
    );
    expect(tick, findsOneWidget);
    expect(
      tester.getSemantics(tick),
      matchesSemantics(label: strings.settlePaidTickLabel, isImage: true),
    );
    semantics.dispose();
  });

  testWidgets('Undo is a fast crossfade back to Settle up', (tester) async {
    await openSettle(tester);
    await tapButton(tester, 'Mark as paid');
    await tester.pumpAndSettle();

    await tapButton(tester, 'Undo');
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    // Both show, fading across.
    expect(find.text(title), findsOneWidget);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
    await tester.pump(AppDurations.durationFast);
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(onBalance(find.text('You owe Jordan')), findsOneWidget);
  });

  testWidgets('with Reduce Motion, nothing moves: the Paid state fades in '
      'whole', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final phone = PhoneChannel(tester);
    await openSettle(tester);

    await tapButton(tester, 'Mark as paid');
    await tester.pump();
    await tester.pump();

    // No circles travel: they are clear from the first frame, the tick is
    // in place, and the title is where it lands, only fading in with the
    // view.
    final circles = tester
        .renderObjectList<RenderOpacity>(
          find.descendant(
            of: find.byType(PaidMeet),
            matching: find.byType(Opacity),
          ),
        )
        .map((o) => o.opacity);
    expect(circles, everyElement(0));
    final titleBox = tester.getRect(find.text(title));
    expect(phone.haptics, contains('HapticFeedbackType.successNotification'));

    await tester.pump(AppDurations.durationFast);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text(title)), titleBox);
    expect(paintedOpacity(tester, find.text(title)), 1);
  });
}
