// themes-1's close: what the app draws in its accent on `plum` outside the
// birthday card (a toast's draining line, the brand mark, the dots of
// Secret Santa's match) reads `accent-on-primary`. A theme's own accent can
// be too close to its plum to see there, and so is coral in the app's own
// dark look (Caleb, Dec 28, 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/brand/mark_colors.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/widgets/match_burst.dart';

import '../core/widgets/harness.dart';
import 'worn_theme.dart';

void main() {
  for (final theme in groupThemes) {
    final c = GroupThemeColors.of(theme, Brightness.light);

    test('${theme.name}: the mark on plum', () {
      for (final brightness in Brightness.values) {
        final side = GroupThemeColors.of(theme, brightness);
        expect(MarkColors.onPlum(side).right, side.accentOnPrimary);
        expect(side.accentOnPrimary, isNot(side.coral));
      }
    });

    testWidgets('${theme.name}: a toast\'s draining line', (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Hide',
            onPressed: () => ToastHost.of(
              context,
            ).show(AppToastMessage.undo('Hidden', onUndo: () {})),
          ),
        ),
        around: (page) => wearing(
          AppColors.light,
          theme: theme,
          child: ToastHost(child: page),
        ),
      );
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      final line = tester.widget<ColoredBox>(
        find.descendant(
          of: find.descendant(
            of: find.byType(AppToastView),
            matching: find.byType(FractionallySizedBox),
          ),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(line.color, c.accentOnPrimary);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('${theme.name}: the match\'s dots', (tester) async {
      await pumpComponent(
        tester,
        wearing(
          AppColors.light,
          theme: theme,
          child: const SizedBox(height: 200, child: MatchBurst(run: 0.15)),
        ),
      );
      expect(
        find.byType(MatchBurst),
        paints
          ..circle(color: c.accentOnPrimary)
          ..circle(color: c.sunny),
      );
    });
  }
}
