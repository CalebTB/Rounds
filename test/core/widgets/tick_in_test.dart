// TickIn, Motion 5's "counts tick": new words rise space-1 into place on
// Settle in durationFast; with Reduce Motion on the old words crossfade to
// the new in place. Nothing moves on the first build or for the same words.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

Widget tick(String words) => TickIn(value: words, child: Text(words));

double dropOf(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(
        of: find.byType(TickIn),
        matching: find.byType(Transform),
      ),
    )
    .transform
    .getTranslation()
    .y;

double opacityOf(WidgetTester tester, String words) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text(words), matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  testWidgets('first built, it is in place', (tester) async {
    await pumpComponent(tester, tick('1 going'));
    expect(dropOf(tester), 0);
    expect(opacityOf(tester, '1 going'), 1);
  });

  testWidgets('new words rise space-1 into place in durationFast', (
    tester,
  ) async {
    await pumpComponent(tester, tick('1 going'));
    await pumpComponent(tester, tick('2 going'));
    expect(find.text('1 going'), findsNothing);
    expect(dropOf(tester), AppSpacing.space1);
    expect(opacityOf(tester, '2 going'), 0);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(dropOf(tester), inExclusiveRange(0, AppSpacing.space1));
    expect(opacityOf(tester, '2 going'), inExclusiveRange(0, 1));

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(dropOf(tester), 0);
    expect(opacityOf(tester, '2 going'), 1);
  });

  testWidgets('the same words don\'t tick', (tester) async {
    await pumpComponent(tester, tick('1 going'));
    await pumpComponent(tester, tick('1 going'));
    expect(dropOf(tester), 0);
  });

  testWidgets('with Reduce Motion on, the old words crossfade to the new in '
      'place', (tester) async {
    await pumpComponent(tester, tick('1 going'), reduceMotion: true);
    await pumpComponent(tester, tick('2 going'), reduceMotion: true);
    expect(
      find.descendant(
        of: find.byType(TickIn),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
    await tester.pump(MotionPlan.fade.duration ~/ 2);
    expect(opacityOf(tester, '1 going'), inExclusiveRange(0, 1));
    expect(opacityOf(tester, '2 going'), inExclusiveRange(0, 1));
    expect(
      tester.getTopLeft(find.text('2 going')),
      tester.getTopLeft(find.text('1 going')),
    );

    await tester.pump(MotionPlan.fade.duration);
    expect(find.text('1 going'), findsNothing);
    expect(find.text('2 going'), findsOneWidget);
  });
}
