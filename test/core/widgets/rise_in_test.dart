import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

double opacityOf(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(of: find.byType(RiseIn), matching: find.byType(Opacity)),
    )
    .opacity;

double dropOf(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(
        of: find.byType(RiseIn),
        matching: find.byType(Transform),
      ),
    )
    .transform
    .getTranslation()
    .y;

void main() {
  testWidgets('waits its turn, then rises space-2 into place in durationFast', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const RiseIn(
        order: 2,
        after: AppDurations.durationFast,
        child: Text('Up next'),
      ),
    );
    expect(opacityOf(tester), 0);
    expect(dropOf(tester), AppSpacing.space2);

    // Still waiting: durationFast, then two staggers.
    await tester.pump(
      AppDurations.durationFast + AppDurations.durationStagger * 2,
    );
    expect(opacityOf(tester), 0);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(opacityOf(tester), inExclusiveRange(0, 1));
    expect(dropOf(tester), inExclusiveRange(0, AppSpacing.space2));

    await tester.pumpAndSettle();
    expect(opacityOf(tester), 1);
    expect(dropOf(tester), 0);
  });

  testWidgets('told how far and how long, it rises that far over that long', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const RiseIn(
        distance: AppSpacing.space3,
        length: AppDurations.durationBase,
        child: Text('Hot sauce set'),
      ),
    );
    expect(dropOf(tester), AppSpacing.space3);
    // Past where the default durationFast would have ended, still rising.
    await tester.pump(AppDurations.durationFast);
    expect(opacityOf(tester), inExclusiveRange(0, 1));
    expect(dropOf(tester), inExclusiveRange(0, AppSpacing.space3));
    await tester.pump(AppDurations.durationBase - AppDurations.durationFast);
    expect(opacityOf(tester), 1);
    expect(dropOf(tester), 0);
  });

  testWidgets('the fade-only kind never moves', (tester) async {
    await pumpComponent(
      tester,
      const RiseIn(rises: false, child: Text('Home')),
    );
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(dropOf(tester), 0);
    expect(opacityOf(tester), inExclusiveRange(0, 1));
  });

  testWidgets('with Reduce Motion on it is in place from the start', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const RiseIn(order: 3, child: Text('Up next')),
      reduceMotion: true,
    );
    expect(opacityOf(tester), 1);
    expect(dropOf(tester), 0);
  });

  testWidgets('not playing, it is simply there', (tester) async {
    await pumpComponent(
      tester,
      const RiseIn(play: false, child: Text('Up next')),
    );
    expect(opacityOf(tester), 1);
  });

  testWidgets('the words never change size while they rise', (tester) async {
    await pumpComponent(tester, const RiseIn(child: Text('Up next')));
    await tester.pump(AppDurations.durationFast ~/ 2);
    for (final scaling in [KeptScale, ScaleTransition]) {
      expect(
        find.descendant(
          of: find.byType(RiseIn),
          matching: find.byType(scaling),
        ),
        findsNothing,
      );
    }
  });
}
