import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/push_transition.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// A first screen with a button that pushes a second one the usual way,
/// so the theme's page transition is what moves it.
Widget pusher() => Builder(
  builder: (context) => AppButton(
    label: 'Open',
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Center(child: Text('Pushed'))),
      ),
    ),
  ),
);

Future<void> push(WidgetTester tester, TargetPlatform platform) async {
  await pumpComponent(tester, pusher(), platform: platform);
  await tester.tap(find.byType(AppButton));
  await tester.pumpAndSettle();
  expect(find.text('Pushed'), findsOneWidget);
}

void main() {
  testWidgets('a pushed screen slides in over durationBase', (tester) async {
    await pumpComponent(tester, pusher());
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final halfway = tester.getTopLeft(find.text('Pushed')).dx;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Pushed')).dx, lessThan(halfway));
  });

  group('the screen underneath', () {
    /// The dim on the first screen, which the pushed one covers.
    double underBrightness(WidgetTester tester) => tester
        .widget<Dim>(
          find.ancestor(of: find.byType(AppButton), matching: find.byType(Dim)),
        )
        .brightness;

    testWidgets('dims to 85% as the next one slides in, and back on Back', (
      tester,
    ) async {
      await pumpComponent(tester, pusher());
      expect(underBrightness(tester), 1);

      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 2);
      final halfway = underBrightness(tester);
      expect(halfway, lessThan(1));
      expect(halfway, greaterThan(MotionAmounts.pushUnderBrightness));

      await tester.pump(AppDurations.durationBase ~/ 2);
      expect(underBrightness(tester), MotionAmounts.pushUnderBrightness);

      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(underBrightness(tester), 1);
    });

    testWidgets('with Reduce Motion on it neither moves nor dims', (
      tester,
    ) async {
      await pumpComponent(tester, pusher(), reduceMotion: true);
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(find.byType(DimTransition), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppPushTransition),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
    });
  });

  test('the theme imports nothing from the widgets', () {
    final themeFiles = Directory('lib/core/theme')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in themeFiles) {
      expect(
        file.readAsStringSync(),
        isNot(contains('widgets/')),
        reason: '${file.path} would make an import cycle with the widgets',
      );
    }
  });

  testWidgets('on iPhone a swipe from the left edge goes back', (tester) async {
    await push(tester, TargetPlatform.iOS);
    await tester.timedDragFrom(
      const Offset(AppSpacing.space1, AppSizes.contentMax / 2),
      const Offset(AppSizes.contentMax / 2, 0),
      AppDurations.durationBase,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsNothing);
    expect(find.byType(AppButton), findsOneWidget);
  });

  testWidgets('a short swipe that lets go early stays', (tester) async {
    await push(tester, TargetPlatform.iOS);
    await tester.timedDragFrom(
      const Offset(AppSpacing.space1, AppSizes.contentMax / 2),
      const Offset(AppSpacing.space8, 0),
      AppDurations.durationSlow,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsOneWidget);
  });

  testWidgets('on Android the phone\'s own back does it instead', (
    tester,
  ) async {
    await push(tester, TargetPlatform.android);
    await tester.timedDragFrom(
      const Offset(AppSpacing.space1, AppSizes.contentMax / 2),
      const Offset(AppSizes.contentMax / 2, 0),
      AppDurations.durationBase,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsOneWidget);
  });
}
