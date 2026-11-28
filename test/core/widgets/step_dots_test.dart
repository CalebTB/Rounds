import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// The dots' boxes, left to right.
List<Rect> dotsOf(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: find.byType(StepDots),
            matching: find.byType(SizedBox),
          )
          .evaluate())
    tester.getRect(find.byElementPredicate((e) => e == element)),
];

void main() {
  testWidgets('the current step is a plum pill, the others lavender dots', (
    tester,
  ) async {
    await pumpComponent(tester, const StepDots(step: 1, total: 2));

    final dots = dotsOf(tester);
    expect(dots, hasLength(2));
    expect(dots[0].width, AppSpacing.space6);
    expect(dots[1].width, ComponentAmounts.stepDot);
    expect(dots[0].height, ComponentAmounts.stepDot);
    expect(dots[1].left - dots[0].right, ComponentAmounts.stepDot);
    expect(paintedIn(colors.plum), findsOneWidget);
    expect(paintedIn(colors.lavender), findsOneWidget);
  });

  testWidgets('step 2 of 2 puts the pill last', (tester) async {
    await pumpComponent(tester, const StepDots(step: 2, total: 2));
    final dots = dotsOf(tester);
    expect(dots[0].width, ComponentAmounts.stepDot);
    expect(dots[1].width, AppSpacing.space6);
  });

  testWidgets('a screen reader hears "Step 1 of 2"', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, const StepDots(step: 1, total: 2));
    expect(find.bySemanticsLabel('Step 1 of 2'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a drawing: the same size at the largest text', (tester) async {
    await pumpComponent(
      tester,
      const StepDots(step: 1, total: 2),
      textScale: largestText,
    );
    expect(dotsOf(tester)[0].width, AppSpacing.space6);
    expect(dotsOf(tester)[0].height, ComponentAmounts.stepDot);
  });

  group('the setup steps top bar', () {
    testWidgets('the dots sit in the middle, with no back on the first step', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const AppTopBar.steps(step: 1, total: 2),
        margins: false,
      );
      expect(find.byType(TopBarBackArrow), findsNothing);
      expect(tester.getCenter(find.byType(StepDots)).dx, 390 / 2);
    });

    testWidgets('the back chevron goes back and says where to', (tester) async {
      final semantics = tester.ensureSemantics();
      var back = 0;
      await pumpComponent(
        tester,
        AppTopBar.steps(
          step: 2,
          total: 2,
          onBack: () => back++,
          backTo: 'Your profile',
        ),
        margins: false,
      );
      expect(tester.getCenter(find.byType(StepDots)).dx, 390 / 2);
      expect(find.bySemanticsLabel('Back to Your profile'), findsOneWidget);
      final arrow = tester.getRect(find.byType(TopBarBackArrow));
      expect(arrow.left, AppSpacing.space3);
      expect(arrow.width, greaterThanOrEqualTo(AppSizes.tapMin));
      await tester.tap(find.byType(TopBarBackArrow));
      expect(back, 1);
      semantics.dispose();
    });

    for (final width in [smallPhone, largePhone]) {
      testWidgets('holds at $width wide and the largest text', (tester) async {
        await pumpComponent(
          tester,
          AppTopBar.steps(step: 2, total: 2, onBack: () {}),
          width: width,
          textScale: largestText,
          margins: false,
        );
        expect(tester.takeException(), isNull);
        expect(tester.getCenter(find.byType(StepDots)).dx, width / 2);
      });
    }
  });
}
