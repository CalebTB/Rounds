import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// The Window component (design/system/components/Window, whats-new-1
/// Part B). The deck and the route are tested through What's new, in
/// test/features/whats_new/deck/.
void main() {
  testWidgets('a window is a surface panel with radius-xl, shadow-float and '
      'the outline edge, padded space-4', (tester) async {
    await pumpComponent(tester, const AppWindow(child: Text('Inside')));
    final panel = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('Inside'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final look = panel.decoration as BoxDecoration;
    expect(look.color, colors.surface);
    expect(look.borderRadius, BorderRadius.circular(AppRadii.radiusXl));
    expect(look.border, Border.all(color: colors.outline));
    expect(look.boxShadow, AppShadows.light.shadowFloat);
    final inside = tester.getRect(find.text('Inside'));
    final outside = tester.getRect(find.byType(AppWindow));
    expect(inside.left - outside.left, AppSpacing.space4);
    expect(inside.top - outside.top, AppSpacing.space4);
  });

  testWidgets('the heading: overline in coral-ink, title-1 as a header, and '
      'a close button', (tester) async {
    var closed = false;
    await pumpComponent(
      tester,
      WindowHeading(
        overline: 'WHAT’S NEW IN 1.6',
        overlineIcon: AppIcons.sparkle,
        title: 'What’s new',
        closeLabel: 'Close',
        onClose: () => closed = true,
      ),
    );
    expect(inkOf(tester, 'WHAT’S NEW IN 1.6'), colors.coralInk);
    expect(
      tester.widget<Text>(find.text('What’s new')).style?.fontSize,
      AppTextStyles.title1.fontSize,
    );
    expect(
      tester.getSemantics(find.text('What’s new')),
      matchesSemantics(label: 'What’s new', isHeader: true),
    );
    await tester.tap(find.bySemanticsLabel('Close'));
    expect(closed, isTrue);
  });

  testWidgets('the heading holds at the largest text on the smallest phone', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      WindowHeading(
        overline: 'WHAT’S NEW IN 1.6',
        overlineIcon: AppIcons.sparkle,
        title: 'What’s new',
        closeLabel: 'Close',
        onClose: () {},
      ),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the dots: the current one a plum pill, the rest text-subtle, '
      'heard as one label', (tester) async {
    await pumpComponent(
      tester,
      const Center(child: WindowDots(index: 1, count: 3, label: 'Card 2 of 3')),
    );
    expect(paintedIn(colors.plum), findsOneWidget);
    expect(paintedIn(colors.textSubtle), findsNWidgets(2));
    expect(find.bySemanticsLabel('Card 2 of 3'), findsOneWidget);
  });

  test('a filling window keeps its padding and half its picture', () {
    const inner = 390 - 4 * AppSpacing.space4;
    expect(
      WindowFit.leastFillingWindow(390),
      closeTo(inner * 9 / 16 / 2 + 2 * AppSpacing.space4, 0.001),
    );
    expect(const WindowFit(WindowLayout.deck).inset, WhatsNewAmounts.sideInset);
    expect(const WindowFit(WindowLayout.fills).inset, AppSpacing.space4);
    expect(const WindowFit(WindowLayout.scrolls).peeks, isFalse);
  });
}
