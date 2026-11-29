// KeptSwitcher, when its child comes back while still fading out: as Check
// your email's button does when a wrong code's answer comes back within
// `durationFast` of typing (Send a new code, Open mail app, Send a new
// code again).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../harness.dart';

/// A switcher showing [shown], a word keyed by itself.
class _Shows extends StatelessWidget {
  const _Shows(this.shown);

  final String shown;

  @override
  Widget build(BuildContext context) => KeptSwitcher(
    duration: AppDurations.durationFast,
    switchInCurve: MotionPlan.fade.curve,
    switchOutCurve: MotionPlan.fade.curve,
    child: Text(shown, key: ValueKey(shown)),
  );
}

/// The opacity [text] is painted at, through its fade.
double opacityOf(WidgetTester tester, String text) => tester
    .widget<FadeTransition>(
      find
          .ancestor(of: find.text(text), matching: find.byType(FadeTransition))
          .first,
    )
    .opacity
    .value;

void main() {
  testWidgets('a child that comes back mid-fade takes its leaving place back '
      'and fades in from where it was, with no second copy', (tester) async {
    await pumpComponent(tester, const _Shows('Wait'));
    await pumpComponent(tester, const _Shows('Mail'));
    await tester.pump(AppDurations.durationFast ~/ 3);
    final leftAt = opacityOf(tester, 'Wait');
    expect(leftAt, inExclusiveRange(0, 1));

    await pumpComponent(tester, const _Shows('Wait'));
    expect(tester.takeException(), isNull);
    expect(find.text('Wait'), findsOneWidget);
    expect(opacityOf(tester, 'Wait'), closeTo(leftAt, 0.001));

    await tester.pumpAndSettle();
    expect(find.text('Wait'), findsOneWidget);
    expect(find.text('Mail'), findsNothing);
    expect(opacityOf(tester, 'Wait'), 1);
  });

  testWidgets('back and forth within one fade, it ends on the last child', (
    tester,
  ) async {
    await pumpComponent(tester, const _Shows('Wait'));
    for (final shown in ['Mail', 'Wait', 'Mail', 'Wait', 'Mail']) {
      await pumpComponent(tester, _Shows(shown));
      await tester.pump(AppDurations.durationFast ~/ 10);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text('Mail'), findsOneWidget);
    expect(find.text('Wait'), findsNothing);
  });
}
