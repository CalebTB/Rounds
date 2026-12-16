import 'package:flutter/gestures.dart' show kPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/push_transition.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

void main() {
  group('the Reduce Motion helper', () {
    Future<MotionPlan> planWith(WidgetTester tester, bool reduce) async {
      late MotionPlan plan;
      await pumpComponent(
        tester,
        Builder(
          builder: (context) {
            plan = ReduceMotion.plan(
              context,
              duration: AppDurations.durationBase,
              curve: AppEasing.easeGlide,
            );
            return const SizedBox.shrink();
          },
        ),
        reduceMotion: reduce,
      );
      return plan;
    }

    testWidgets('picks the fast crossfade when Reduce Motion is on', (
      tester,
    ) async {
      final plan = await planWith(tester, true);
      expect(plan.crossfade, isTrue);
      expect(plan.moves, isFalse);
      expect(plan.duration, AppDurations.durationFast);
      expect(plan.curve, AppEasing.easeSettle);
    });

    /// The plan on a phone whose own setting is [features], as Flutter
    /// reports it: the iPhone's Reduce Motion sets only `reduceMotion`,
    /// Android's Remove animations only `disableAnimations`.
    Future<MotionPlan> planOnPhone(
      WidgetTester tester,
      FakeAccessibilityFeatures features,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      late MotionPlan plan;
      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: Builder(
            builder: (context) {
              plan = ReduceMotion.plan(
                context,
                duration: AppDurations.durationBase,
                curve: AppEasing.easeGlide,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return plan;
    }

    testWidgets("the iPhone's Reduce Motion picks the crossfade", (
      tester,
    ) async {
      final plan = await planOnPhone(
        tester,
        const FakeAccessibilityFeatures(reduceMotion: true),
      );
      expect(plan.crossfade, isTrue);
    });

    testWidgets("Android's Remove animations picks the crossfade", (
      tester,
    ) async {
      final plan = await planOnPhone(
        tester,
        const FakeAccessibilityFeatures(disableAnimations: true),
      );
      expect(plan.crossfade, isTrue);
    });

    testWidgets('neither setting keeps the motion as drawn', (tester) async {
      final plan = await planOnPhone(tester, const FakeAccessibilityFeatures());
      expect(plan.crossfade, isFalse);
    });

    testWidgets('keeps the motion as drawn when it is off', (tester) async {
      final plan = await planWith(tester, false);
      expect(plan.crossfade, isFalse);
      expect(plan.duration, AppDurations.durationBase);
      expect(plan.curve, AppEasing.easeGlide);
    });
  });

  group('the press', () {
    double brightness(WidgetTester tester) => tester
        .widget<Dim>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(Dim),
          ),
        )
        .brightness;

    double scale(WidgetTester tester) =>
        tester.widget<KeptScale>(find.byType(KeptScale)).scale;

    /// Presses and holds the button for [hold] once the press shows, and
    /// reports the scale and brightness it reached, then after release.
    Future<({double scale, double brightness, double released})> press(
      WidgetTester tester, {
      required bool reduce,
      required Duration hold,
    }) async {
      await pumpComponent(
        tester,
        AppButton(label: 'Create event', onPressed: () {}),
        reduceMotion: reduce,
      );
      expect(brightness(tester), 1);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppButton)),
      );
      // Inside a scrolling page the press shows once the tap has won over
      // the scroll, after Flutter's press timeout.
      await tester.pump(kPressTimeout);
      await tester.pump(hold);
      final held = (scale: scale(tester), brightness: brightness(tester));
      await gesture.up();
      await tester.pumpAndSettle();
      return (
        scale: held.scale,
        brightness: held.brightness,
        released: brightness(tester),
      );
    }

    testWidgets('scales to 0.95 and dims to 93% in durationPress', (
      tester,
    ) async {
      final pressed = await press(
        tester,
        reduce: false,
        hold: AppDurations.durationPress,
      );
      expect(pressed.scale, MotionAmounts.pressScale);
      expect(pressed.brightness, MotionAmounts.pressBrightness);
      expect(pressed.released, 1);
    });

    testWidgets('with Reduce Motion on it only dims, over durationFast', (
      tester,
    ) async {
      final early = await press(
        tester,
        reduce: true,
        hold: AppDurations.durationPress,
      );
      expect(early.scale, 1);
      // Still fading: the dim takes durationFast, not durationPress.
      expect(early.brightness, greaterThan(MotionAmounts.pressBrightness));
      expect(early.brightness, lessThan(1));

      final held = await press(
        tester,
        reduce: true,
        hold: AppDurations.durationFast,
      );
      expect(held.scale, 1);
      expect(held.brightness, MotionAmounts.pressBrightness);
      expect(held.released, 1);
    });
  });

  group('the push', () {
    Future<void> pumpPush(WidgetTester tester, bool reduce) => pumpComponent(
      tester,
      const SizedBox(
        height: AppSizes.rowMin,
        child: AppPushTransition(
          animation: AlwaysStoppedAnimation(0.5),
          secondaryAnimation: AlwaysStoppedAnimation(0),
          child: Text('Next screen'),
        ),
      ),
      reduceMotion: reduce,
    );

    testWidgets('slides when motion is on', (tester) async {
      await pumpPush(tester, false);
      // The page itself is pushed with one too; this is the inner one.
      final push = find.byType(AppPushTransition).last;
      expect(
        find.descendant(of: push, matching: find.byType(SlideTransition)),
        findsWidgets,
      );
      expect(
        find.descendant(of: push, matching: find.byType(FadeTransition)),
        findsNothing,
      );
    });

    testWidgets('becomes a crossfade with Reduce Motion on', (tester) async {
      await pumpPush(tester, true);
      final push = find.byType(AppPushTransition).last;
      expect(
        find.descendant(of: push, matching: find.byType(FadeTransition)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: push, matching: find.byType(SlideTransition)),
        findsNothing,
      );
    });

    test('appPageTransitions is Motion 10 on every platform', () {
      final builders = appPageTransitions.builders;
      for (final platform in TargetPlatform.values) {
        expect(builders[platform], isA<AppPushTransitionsBuilder>());
      }
      const builder = AppPushTransitionsBuilder();
      expect(builder.transitionDuration, AppDurations.durationBase);
      expect(builder.reverseTransitionDuration, AppDurations.durationBase);
    });
  });

  group('the tab crossfade', () {
    double opacityOf(WidgetTester tester, String text) => tester
        .widget<KeptOpacity>(
          find.ancestor(
            of: find.text(text),
            matching: find.byType(KeptOpacity),
          ),
        )
        .opacity;

    Widget tabs(int index) => SizedBox(
      height: AppSizes.rowMin,
      child: TabCrossfade(
        index: index,
        children: const [Text('Home body'), Text('Events body')],
      ),
    );

    testWidgets('shows only the current tab and keeps the others built', (
      tester,
    ) async {
      await pumpComponent(tester, tabs(0));
      expect(opacityOf(tester, 'Home body'), 1);
      expect(opacityOf(tester, 'Events body'), 0);

      await pumpComponent(tester, tabs(1));
      await tester.pump(AppDurations.durationFast);
      expect(opacityOf(tester, 'Home body'), 0);
      expect(opacityOf(tester, 'Events body'), 1);
      expect(find.text('Home body'), findsOneWidget);
    });
  });
}
