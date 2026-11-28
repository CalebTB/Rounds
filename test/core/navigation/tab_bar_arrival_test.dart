import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/tab_bar_arrival.dart';
import 'package:rounds/core/theme/theme.dart';

import '../widgets/harness.dart';

/// How far below its place the tab bar is, as a share of its height.
double belowOf(WidgetTester tester) {
  final slide = find.descendant(
    of: find.byType(TabBarArrival),
    matching: find.byType(FractionalTranslation),
  );
  if (slide.evaluate().isEmpty) return 0;
  return tester.widget<FractionalTranslation>(slide).translation.dy;
}

const bar = ColoredBox(color: Colors.transparent, child: Text('Home'));

void main() {
  testWidgets('on the first arrival it waits for Home to start rising, then '
      'slides up in durationBase', (tester) async {
    await pumpComponent(
      tester,
      const TabBarArrival(arriving: true, child: bar),
    );
    expect(belowOf(tester), 1);

    // Still waiting, just before the last setup step has faded and three
    // blocks of Home have started.
    final wait = AppDurations.durationFast + AppDurations.durationStagger * 3;
    await tester.pump(wait - AppDurations.durationStagger);
    expect(belowOf(tester), 1);

    await tester.pump(
      AppDurations.durationStagger + AppDurations.durationBase ~/ 2,
    );
    expect(belowOf(tester), inExclusiveRange(0, 1));

    await tester.pumpAndSettle();
    expect(belowOf(tester), 0);
  });

  testWidgets('every other time it is simply there', (tester) async {
    await pumpComponent(
      tester,
      const TabBarArrival(arriving: false, child: bar),
    );
    expect(belowOf(tester), 0);
  });

  testWidgets('with Reduce Motion on it never slides', (tester) async {
    await pumpComponent(
      tester,
      const TabBarArrival(arriving: true, child: bar),
      reduceMotion: true,
    );
    expect(belowOf(tester), 0);
    await tester.pump(AppDurations.durationBase);
    expect(belowOf(tester), 0);
  });
}
