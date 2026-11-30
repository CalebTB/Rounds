// Unfold (Motion 19, "Custom opens its controls below"): the height grows
// on easeSettle in durationBase while it fades in; with Reduce Motion on
// it takes its room at once and only fades; folded, nothing is built.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import 'harness.dart';

class _Held extends StatefulWidget {
  const _Held();

  @override
  State<_Held> createState() => _HeldState();
}

class _HeldState extends State<_Held> {
  bool open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextButton(
        onPressed: () => setState(() => open = !open),
        child: const Text('Toggle'),
      ),
      Unfold(
        open: open,
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.space8),
          child: Text('Inside'),
        ),
      ),
    ],
  );
}

double heightOf(WidgetTester tester) =>
    tester.getSize(find.byType(Unfold)).height;

void main() {
  testWidgets('folded it takes no room and builds nothing', (tester) async {
    await pumpComponent(tester, const _Held());
    expect(heightOf(tester), 0);
    expect(find.text('Inside'), findsNothing);
  });

  testWidgets('it grows in durationBase as it fades in, and folds back', (
    tester,
  ) async {
    await pumpComponent(tester, const _Held());
    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle();
    final full = heightOf(tester);
    expect(full, greaterThan(0));

    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle();
    expect(heightOf(tester), 0);

    await tester.tap(find.text('Toggle'));
    await tester.pump();
    await tester.pump(AppDurations.durationBase * 0.5);
    final midway = heightOf(tester);
    expect(midway, greaterThan(0));
    expect(midway, lessThan(full));
    await tester.pump(AppDurations.durationBase);
    expect(heightOf(tester), full);
    expect(paintedOpacity(tester, find.text('Inside')), 1);
  });

  testWidgets('with Reduce Motion on it takes its room at once and only '
      'fades, in durationFast', (tester) async {
    await pumpComponent(tester, const _Held(), reduceMotion: true);
    await tester.tap(find.text('Toggle'));
    await tester.pump();
    await tester.pump(AppDurations.durationFast * 0.5);
    final shownHeight = heightOf(tester);
    final opacity = paintedOpacity(tester, find.text('Inside'));
    await tester.pumpAndSettle();
    expect(shownHeight, heightOf(tester));
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));
  });
}
