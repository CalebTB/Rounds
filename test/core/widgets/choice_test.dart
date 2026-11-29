// The choice, as the RSVP uses it (SegmentedControl README, Choice and
// Rules), and its motion, Motion 5 · RSVP pick: the press squeezes, a first
// answer pops the plum in, a changed one slides it across, a put-back
// answer goes back the same way, and Reduce Motion crossfades instead. A
// light haptic on every pick.
import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'choice_support.dart';
import '../../support/real_font.dart';
import 'harness.dart';

final hostKey = GlobalKey<AnswerHostState>();

Future<void> pumpHost(
  WidgetTester tester, {
  Answer? start,
  bool reduceMotion = false,
}) => pumpComponent(
  tester,
  AnswerHost(key: hostKey, start: start),
  reduceMotion: reduceMotion,
);

AnswerHostState host() => hostKey.currentState!;

void main() {
  // Real letter widths, so the three answers sit side by side as on a
  // phone.
  setUpAll(loadRoboto);

  group('the look', () {
    testWidgets('a surface track with radius-md and the outline edge', (
      tester,
    ) async {
      await pumpHost(tester);
      final track = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(ChoiceTrack),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final look = track.decoration as BoxDecoration;
      expect(look.color, colors.surface);
      expect(look.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
      expect(look.border, Border.all(color: colors.outline));
    });

    testWidgets('nothing is picked until you answer', (tester) async {
      await pumpHost(tester);
      expect(trackOf(tester).pillOpacity, 0);
      for (final option in rsvpOptions) {
        expect(inkOf(tester, option.label), colors.text);
      }
      expect(find.byType(ChoiceTrack), isNot(paints..rrect()));
    });

    testWidgets('your answer is plum with on-plum words', (tester) async {
      await pumpHost(tester, start: Answer.maybe);
      final track = trackOf(tester);
      expect(track.pillAt, 1);
      expect(track.pillOpacity, 1);
      expect(track.pillColor, colors.plum);
      expect(track.pillRadius, AppRadii.radiusSm);
      expect(inkOf(tester, 'Maybe'), colors.onPlum);
      expect(inkOf(tester, 'Going'), colors.text);
      // Painted exactly under Maybe.
      final origin = tester.getTopLeft(find.byType(ChoiceTrack));
      final maybe = tester.getRect(segmentOf('Maybe')).shift(-origin);
      expect(
        find.byType(ChoiceTrack),
        paints..rrect(
          color: colors.plum,
          rrect: RRect.fromRectAndRadius(
            maybe,
            const Radius.circular(AppRadii.radiusSm),
          ),
        ),
      );
    });

    testWidgets('equal widths, segments at least 34 tall, the whole control '
        'at least tap-min', (tester) async {
      await pumpHost(tester);
      final widths = {
        for (final option in rsvpOptions)
          tester.getSize(segmentOf(option.label)).width,
      };
      expect(widths, hasLength(1));
      for (final option in rsvpOptions) {
        final segment = tester.getSize(segmentOf(option.label)).height;
        expect(
          segment,
          greaterThanOrEqualTo(ComponentAmounts.choiceSegmentMin),
        );
        // The README's floor.
        expect(segment, greaterThanOrEqualTo(34));
      }
      expect(
        tester.getSize(find.byType(AppChoice<Answer>)).height,
        greaterThanOrEqualTo(AppSizes.tapMin),
      );
      // Inside the track's space-1 padding, space-1 apart.
      final going = tester.getRect(segmentOf('Going'));
      final maybe = tester.getRect(segmentOf('Maybe'));
      final track = tester.getRect(find.byType(ChoiceTrack));
      expect(going.left - track.left, AppSpacing.space1);
      expect(going.top - track.top, AppSpacing.space1);
      expect(maybe.left - going.right, AppSpacing.space1);
    });
  });

  group('Motion 5', () {
    testWidgets('a first answer: plum pops in under it, without sliding', (
      tester,
    ) async {
      await pumpHost(tester);
      await tester.tap(find.text('Maybe'));
      await tester.pump();
      expect(host().picks, [Answer.maybe]);
      var track = trackOf(tester);
      expect(track.pillAt, 1);
      expect(track.pillOpacity, 0);
      expect(track.pillScale, MotionAmounts.choicePopFrom);

      await tester.pump(AppDurations.durationFast ~/ 2);
      track = trackOf(tester);
      expect(track.pillAt, 1, reason: 'a first answer never slides');
      expect(track.pillOpacity, inExclusiveRange(0, 1));
      expect(track.pillScale, greaterThan(MotionAmounts.choicePopFrom));

      await tester.pump(AppDurations.durationFast ~/ 2);
      track = trackOf(tester);
      expect(track.pillAt, 1);
      expect(track.pillOpacity, 1);
      expect(track.pillScale, 1);
    });

    testWidgets('a changed answer slides the plum across in durationFast', (
      tester,
    ) async {
      await pumpHost(tester, start: Answer.going);
      await tester.tap(find.text('Can’t go'));
      await tester.pump();
      expect(trackOf(tester).pillAt, 0);

      await tester.pump(AppDurations.durationFast ~/ 2);
      final mid = trackOf(tester);
      expect(mid.pillAt, greaterThan(0));
      expect(mid.pillOpacity, 1, reason: 'it slides; it doesn\'t fade');
      expect(mid.pillScale, 1, reason: 'it slides; it doesn\'t pop');
      // Words change colour, never size.
      for (final option in rsvpOptions) {
        final style = tester.widget<Text>(find.text(option.label)).style!;
        expect(style.fontSize, AppTextStyles.calloutStrong.fontSize);
      }

      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillAt, 2);
      expect(inkOf(tester, 'Can’t go'), colors.onPlum);
      expect(inkOf(tester, 'Going'), colors.text);
    });

    testWidgets('a failed save puts the answer back: the plum slides back', (
      tester,
    ) async {
      await pumpHost(tester, start: Answer.going);
      await tester.tap(find.text('Maybe'));
      await tester.pumpAndSettle();
      expect(trackOf(tester).pillAt, 1);

      host().putBack(Answer.going);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillAt, lessThan(1));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillAt, 0);
      expect(trackOf(tester).pillOpacity, 1);
      expect(inkOf(tester, 'Going'), colors.onPlum);
      expect(inkOf(tester, 'Maybe'), colors.text);
    });

    testWidgets('a failed first answer goes back to nothing: the plum fades '
        'where it is', (tester) async {
      await pumpHost(tester);
      await tester.tap(find.text('Can’t go'));
      await tester.pumpAndSettle();

      host().putBack(null);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final mid = trackOf(tester);
      expect(mid.pillAt, 2);
      expect(mid.pillOpacity, inExclusiveRange(0, 1));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillOpacity, 0);
      for (final option in rsvpOptions) {
        expect(inkOf(tester, option.label), colors.text);
      }
    });

    testWidgets('a change in the middle of a slide starts from where the '
        'plum is', (tester) async {
      await pumpHost(tester, start: Answer.going);
      await tester.tap(find.text('Can’t go'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final partway = trackOf(tester).pillAt;
      await tester.tap(find.text('Maybe'));
      await tester.pump();
      expect(trackOf(tester).pillAt, closeTo(partway, 0.0001));
      await tester.pumpAndSettle();
      expect(trackOf(tester).pillAt, 1);
    });

    testWidgets('the option pressed squeezes', (tester) async {
      await pumpHost(tester);
      final press = await tester.startGesture(
        tester.getCenter(find.text('Going')),
      );
      // A tap shows as a press once it can't be a scroll.
      await tester.pump(kPressTimeout);
      final squeeze = tester.widget<KeptScale>(
        find.descendant(
          of: segmentOf('Going'),
          matching: find.byType(KeptScale),
        ),
      );
      expect(squeeze.scale, MotionAmounts.pressScale);
      expect(squeeze.duration, AppDurations.durationPress);
      await press.up();
      await tester.pumpAndSettle();
    });

    testWidgets('with Reduce Motion on the plum crossfades: nothing slides '
        'or pops', (tester) async {
      await pumpHost(tester, start: Answer.going, reduceMotion: true);
      // The colour each segment's ground is on its way to: the outer of
      // its two colour tweens (the inner is its words).
      KeptTween<Color?> groundOf(String label) => tester
          .widgetList<KeptTween<Color?>>(
            find.descendant(
              of: segmentOf(label),
              matching: find.byWidgetPredicate((w) => w is KeptTween<Color?>),
            ),
          )
          .first;
      Color? fillOf(String label) => groundOf(label).tween.end;
      expect(trackOf(tester).pillOpacity, 0);
      expect(fillOf('Going'), colors.plum);

      await tester.tap(find.text('Maybe'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillOpacity, 0, reason: 'no sliding plum');
      expect(fillOf('Maybe'), colors.plum);
      expect(fillOf('Going'), colors.plum.withValues(alpha: 0));
      // Halfway through, both are partway: a crossfade.
      final drawn = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(ChoiceTrack),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => (box.decoration as BoxDecoration).color!.a)
          .where((alpha) => alpha > 0 && alpha < 1);
      expect(drawn, hasLength(2));
      final press = groundOf('Maybe');
      expect(press.duration, AppDurations.durationFast);
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(trackOf(tester).pillOpacity, 0);
    });
  });

  group('the pick', () {
    testWidgets('a light haptic on every pick, the same for each answer', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pumpHost(tester);
      for (final label in ['Going', 'Maybe', 'Can’t go']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(host().picks, [Answer.going, Answer.maybe, Answer.cantGo]);
      expect(haptics, List.filled(3, 'HapticFeedbackType.lightImpact'));
    });

    testWidgets('a tap on your answer does nothing', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpHost(tester, start: Answer.going);
      await tester.tap(find.text('Going'));
      await tester.pumpAndSettle();
      expect(host().picks, isEmpty);
      expect(haptics, isEmpty);
    });

    testWidgets('the whole track is the target: its padding goes to the '
        'nearest option', (tester) async {
      await pumpHost(tester);
      final track = tester.getRect(find.byType(ChoiceTrack));
      final maybe = tester.getRect(segmentOf('Maybe'));
      // The track's left edge, in its padding.
      await tester.tapAt(Offset(track.left + 1, track.center.dy));
      await tester.pumpAndSettle();
      // Its top edge, above Maybe.
      await tester.tapAt(Offset(maybe.center.dx, track.top + 1));
      await tester.pumpAndSettle();
      // The gap between Maybe and Can't go, nearer Can't go.
      await tester.tapAt(
        Offset(maybe.right + AppSpacing.space1 * 0.75, track.center.dy),
      );
      await tester.pumpAndSettle();
      expect(host().picks, [Answer.going, Answer.maybe, Answer.cantGo]);
    });
  });

  testWidgets('screen readers hear a group of buttons, the picked one '
      'selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHost(tester, start: Answer.maybe);
    expect(find.bySemanticsLabel('Your RSVP'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Maybe')),
      isSemantics(
        label: 'Maybe',
        isButton: true,
        isEnabled: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    for (final label in ['Going', 'Can’t go']) {
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(
          label: label,
          isButton: true,
          hasSelectedState: true,
          isSelected: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
    }
    semantics.dispose();
  });
}
