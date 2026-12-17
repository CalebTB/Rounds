import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// The Window's buttons (Window README, "Under it"; tour-1, Part C,
/// Builds 6): one large primary button and an optional plain second one.
void main() {
  testWidgets('one large primary button, and nothing under it when there is '
      'no second', (tester) async {
    await pumpComponent(tester, WindowButtons(label: 'Done', onPressed: () {}));
    final button = tester.widget<AppButton>(find.byType(AppButton));
    expect(button.size, AppButtonSize.large);
    expect(button.tone, AppButtonTone.primary);
    expect(find.byType(AppButton), findsOneWidget);
  });

  testWidgets('the second: a plain button-md under the primary, space-2 '
      'away, text-muted on no ground, across the full width', (tester) async {
    await pumpComponent(
      tester,
      WindowButtons(
        label: 'Show me',
        onPressed: () {},
        secondLabel: 'Not now',
        onSecond: () {},
      ),
    );
    final primary = tester.getRect(find.byType(AppButton).first);
    final second = tester.getRect(find.byType(AppButton).last);
    expect(second.top - primary.bottom, AppSpacing.space2);
    expect(second.width, primary.width);
    expect(second.height, greaterThanOrEqualTo(AppSizes.buttonMd));
    final plain = tester.widget<AppButton>(find.byType(AppButton).last);
    expect(plain.size, AppButtonSize.medium);
    expect(plain.tone, AppButtonTone.quiet);
    expect(inkOf(tester, 'Not now'), colors.textMuted);
    expect(
      tester.widget<Text>(find.text('Not now')).style?.fontWeight,
      AppTextStyles.calloutStrong.fontWeight,
    );
  });

  testWidgets('each button does its own thing', (tester) async {
    var primary = 0;
    var second = 0;
    await pumpComponent(
      tester,
      WindowButtons(
        label: 'Show me',
        onPressed: () => primary++,
        secondLabel: 'Not now',
        onSecond: () => second++,
      ),
    );
    await tester.tap(find.text('Show me'));
    await tester.tap(find.text('Not now'));
    expect((primary, second), (1, 1));
  });

  testWidgets('both wrap at the largest text on the smallest phone', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      WindowButtons(
        label: 'Show me',
        onPressed: () {},
        secondLabel: 'Not now',
        onSecond: () {},
      ),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
  });
}
