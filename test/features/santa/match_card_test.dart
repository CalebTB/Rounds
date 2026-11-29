// Motion 8 · Secret Santa reveal on the match card (MvpSantaMatch,
// MvpSantaRevealed): hidden until tapped; the flip over in durationSlow,
// growing to the revealed face; at its halfway point a light haptic, the
// burst and your match landing; Hide flips it back; a reset hides it at
// once, as leaving the screen does; the wiggle until it is first
// revealed; the arrival after a draw (Motion 24); and with Reduce Motion
// the fast crossfade, keeping its length.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/santa/widgets/match_burst.dart';
import 'package:rounds/features/santa/widgets/match_card_controller.dart';
import 'package:rounds/features/santa/widgets/match_flip_box.dart';
import 'package:rounds/features/santa/widgets/popping_face.dart';
import 'package:rounds/features/santa/widgets/revealed_match.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show strings;
import '../../support/reachable.dart' show paintedOpacity;
import 'santa_widgets_kit.dart';

const _slow = AppDurations.durationSlow;
const _frame = Duration(milliseconds: 16);

Finder get tapToReveal => find.text(strings.santaMatchTapToReveal);
Finder get youGot => find.text(strings.santaMatchYouGot.toUpperCase());
Finder get hideButton => find.text(strings.santaMatchHide);

/// Whether [finder] is drawn and can be seen.
bool shows(WidgetTester tester, Finder finder) =>
    paintedOpacity(tester, finder) > 0 &&
    tester
        .widgetList<Visibility>(
          find.ancestor(of: finder, matching: find.byType(Visibility)),
        )
        .every((v) => v.visible);

/// The angle the face holding [finder] is turned to, in radians.
double flipOf(WidgetTester tester, Finder finder) {
  final flip = tester
      .widgetList<Transform>(
        find.ancestor(of: finder, matching: find.byType(Transform)),
      )
      .firstWhere((t) => t.transform.entry(3, 2) != 0)
      .transform;
  return math.atan2(flip.entry(0, 2), flip.entry(0, 0));
}

/// The card's wiggle, in radians.
double wiggleOf(WidgetTester tester) {
  final turn = tester
      .widgetList<Transform>(
        find.ancestor(
          of: find.byType(MatchFlipBox),
          matching: find.byType(Transform),
        ),
      )
      .map((t) => t.transform)
      .firstWhere((m) => m.entry(0, 1) != 0, orElse: Matrix4.identity);
  return math.atan2(turn.entry(1, 0), turn.entry(0, 0));
}

double heightOf(WidgetTester tester) =>
    tester.getSize(find.byType(MatchFlipBox)).height;

PoppingFace matchFace(WidgetTester tester) => tester.widget<PoppingFace>(
  find.descendant(
    of: find.byType(RevealedMatch),
    matching: find.byType(PoppingFace),
  ),
);

double burstOf(WidgetTester tester) =>
    tester.widget<MatchBurst>(find.byType(MatchBurst)).run;

void main() {
  testWidgets('it is hidden until it is tapped', (tester) async {
    await pumpComponent(tester, matchCard());
    expect(shows(tester, tapToReveal), isTrue);
    expect(
      shows(tester, find.text(strings.santaMatchEyebrow.toUpperCase())),
      isTrue,
    );
    expect(shows(tester, find.text('Sam')), isFalse);
    expect(shows(tester, hideButton), isFalse);
    // Nothing reveals it on its own.
    await tester.pump(const Duration(seconds: 30));
    expect(shows(tester, find.text('Sam')), isFalse);
  });

  testWidgets('a tap flips it over in durationSlow, growing to the revealed '
      'face', (tester) async {
    final controller = MatchCardController();
    addTearDown(controller.dispose);
    await pumpComponent(tester, matchCard(controller: controller));
    final hidden = heightOf(tester);
    await tester.tap(tapToReveal);
    expect(controller.revealed, isTrue);
    await tester.pump();
    await tester.pump(_frame * 2);
    expect(flipOf(tester, tapToReveal), inExclusiveRange(0, math.pi / 2));
    expect(shows(tester, tapToReveal), isTrue);
    expect(heightOf(tester), greaterThan(hidden));
    await frames(tester, _slow ~/ 2);
    expect(shows(tester, tapToReveal), isFalse);
    expect(shows(tester, find.text('Sam')), isTrue);
    await frames(tester, _slow ~/ 2);
    await tester.pumpAndSettle();
    expect(flipOf(tester, find.text('Sam')), closeTo(0, 1e-9));
    expect(paintedOpacity(tester, find.text('Sam')), 1);
    expect(shows(tester, hideButton), isTrue);
    expect(heightOf(tester), greaterThan(hidden));
  });

  testWidgets('as it turns, a light haptic lands, the dots burst and your '
      'match pops in', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpComponent(tester, matchCard());
    await tester.tap(tapToReveal);
    await tester.pump();
    var frames = 0;
    while (!shows(tester, youGot)) {
      expect(haptics, isEmpty, reason: 'nothing lands before halfway');
      await tester.pump(_frame);
      expect(++frames, lessThan(_slow.inMilliseconds ~/ 16));
    }
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await tester.pump();
    await tester.pump(AppDurations.durationFast);
    expect(burstOf(tester), inExclusiveRange(0, 1));
    expect(matchFace(tester).scale, inExclusiveRange(0, 1.2));
    await tester.pumpAndSettle();
    expect(matchFace(tester).scale, 1);
    expect(paintedOpacity(tester, find.text('Sam')), 1);
    expect(paintedOpacity(tester, find.text(strings.santaMatchKeepSecret)), 1);
    expect(haptics, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('Hide flips it back to the hidden face, its own height', (
    tester,
  ) async {
    await pumpComponent(tester, matchCard());
    final hidden = heightOf(tester);
    await tester.tap(tapToReveal);
    await tester.pumpAndSettle();
    await tester.tap(hideButton);
    await tester.pump();
    await tester.pump(_frame);
    expect(shows(tester, tapToReveal), isFalse);
    expect(flipOf(tester, youGot), inExclusiveRange(-math.pi / 2, 0));
    await frames(tester, _slow ~/ 2);
    expect(shows(tester, tapToReveal), isTrue);
    expect(shows(tester, youGot), isFalse);
    await tester.pumpAndSettle();
    expect(shows(tester, find.text('Sam')), isFalse);
    expect(heightOf(tester), closeTo(hidden, 0.01));
    expect(flipOf(tester, tapToReveal), closeTo(0, 1e-9));
  });

  testWidgets('a reset hides it at once, as leaving the screen does', (
    tester,
  ) async {
    final controller = MatchCardController();
    addTearDown(controller.dispose);
    await pumpComponent(tester, matchCard(controller: controller));
    final hidden = heightOf(tester);
    controller.reveal();
    await tester.pumpAndSettle();
    expect(shows(tester, find.text('Sam')), isTrue);

    controller.reset();
    await tester.pump();
    expect(controller.revealed, isFalse);
    expect(shows(tester, find.text('Sam')), isFalse);
    expect(shows(tester, tapToReveal), isTrue);
    expect(heightOf(tester), closeTo(hidden, 0.01));
    expect(tester.hasRunningAnimations, isFalse);

    // Back on the screen, the match lands again when it is next revealed.
    await tester.tap(tapToReveal);
    await tester.pump();
    while (!shows(tester, youGot)) {
      await tester.pump(_frame);
    }
    expect(matchFace(tester).scale, lessThan(1));
    await tester.pumpAndSettle();
    expect(matchFace(tester).scale, 1);
  });

  testWidgets('a reset in the middle of the flip hides it at once', (
    tester,
  ) async {
    final controller = MatchCardController();
    addTearDown(controller.dispose);
    await pumpComponent(tester, matchCard(controller: controller));
    await tester.tap(tapToReveal);
    await tester.pump();
    await tester.pump(_slow ~/ 2);
    controller.reset();
    await tester.pump();
    expect(shows(tester, tapToReveal), isTrue);
    expect(flipOf(tester, tapToReveal), 0);
    expect(burstOf(tester), 0);
  });

  testWidgets('the hidden card wiggles until it is first revealed', (
    tester,
  ) async {
    await pumpComponent(tester, matchCard(wiggles: true));
    await tester.pump();
    expect(wiggleOf(tester), 0);
    await tester.pump(MatchTiming.wiggleEvery - _slow ~/ 2);
    expect(wiggleOf(tester), isNot(closeTo(0, 1e-6)));
    await tester.pump(_slow);
    expect(wiggleOf(tester), closeTo(0, 1e-6));

    await tester.tap(tapToReveal);
    await tester.pumpAndSettle();
    await tester.tap(hideButton);
    await tester.pumpAndSettle();
    // It never wiggles again: nothing is left moving.
    expect(tester.hasRunningAnimations, isFalse);
    expect(wiggleOf(tester), 0);
  });

  testWidgets('after a draw it rises in, its dots land, and a success '
      'haptic lands with it', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpComponent(tester, matchCard(arrives: true));
    final drop = tester
        .widgetList<Transform>(
          find.ancestor(
            of: find.byType(MatchFlipBox),
            matching: find.byType(Transform),
          ),
        )
        .map((t) => t.transform.getTranslation().y)
        .firstWhere((y) => y != 0);
    expect(drop, AppSpacing.space6);
    expect(paintedOpacity(tester, find.byType(MatchFlipBox)), 0);
    final dot = find.text(strings.santaMatchDot);
    expect(paintedOpacity(tester, dot.first), 0);
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(
      paintedOpacity(tester, find.byType(MatchFlipBox)),
      inExclusiveRange(0, 1),
    );
    expect(haptics, isEmpty);
    await tester.pump(AppDurations.durationBase ~/ 2);
    await stepPast(tester);
    expect(paintedOpacity(tester, find.byType(MatchFlipBox)), 1);
    for (final element in dot.evaluate()) {
      expect(paintedOpacity(tester, find.byWidget(element.widget)), 1);
    }
    expect(haptics, ['HapticFeedbackType.successNotification']);
  });

  group('with Reduce Motion on', () {
    testWidgets('the faces crossfade in durationFast, with nothing turning '
        'or bursting', (tester) async {
      phoneReducesMotion(tester);
      final haptics = recordHaptics(tester);
      await pumpComponent(tester, matchCard(), reduceMotion: true);
      await tester.tap(tapToReveal);
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(paintedOpacity(tester, tapToReveal), inExclusiveRange(0, 1));
      expect(paintedOpacity(tester, youGot), inExclusiveRange(0, 1));
      expect(flipOf(tester, tapToReveal), 0);
      expect(flipOf(tester, youGot), 0);
      expect(matchFace(tester).scale, 1);
      expect(burstOf(tester), 0);
      await tester.pump(AppDurations.durationFast ~/ 2);
      await stepPast(tester);
      expect(shows(tester, tapToReveal), isFalse);
      expect(paintedOpacity(tester, youGot), 1);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(hideButton);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(paintedOpacity(tester, youGot), inExclusiveRange(0, 1));
      await tester.pump(AppDurations.durationFast ~/ 2);
      await stepPast(tester);
      expect(shows(tester, youGot), isFalse);
      expect(paintedOpacity(tester, tapToReveal), 1);
    });

    testWidgets('it doesn\'t wiggle, and it arrives by fading in', (
      tester,
    ) async {
      phoneReducesMotion(tester);
      await pumpComponent(
        tester,
        matchCard(wiggles: true, arrives: true),
        reduceMotion: true,
      );
      expect(paintedOpacity(tester, find.byType(MatchFlipBox)), 0);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(
        paintedOpacity(tester, find.byType(MatchFlipBox)),
        inExclusiveRange(0, 1),
      );
      final moved = tester
          .widgetList<Transform>(
            find.ancestor(
              of: find.byType(MatchFlipBox),
              matching: find.byType(Transform),
            ),
          )
          .map((t) => t.transform.getTranslation().y);
      expect(moved, everyElement(0));
      await tester.pumpAndSettle();
      expect(paintedOpacity(tester, find.byType(MatchFlipBox)), 1);
      expect(wiggleOf(tester), 0);
    });
  });
}
