// Unfold's openAfter and foldAfter (Motion 35 · Santa ask): an opening or
// a folding waits that long first, a change back before it plays calls it
// off, and with Reduce Motion on nothing waits.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

class _Held extends StatefulWidget {
  const _Held({required this.openAfter, required this.foldAfter});

  final Duration openAfter;
  final Duration foldAfter;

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
        openAfter: widget.openAfter,
        foldAfter: widget.foldAfter,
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

Future<void> toggle(WidgetTester tester) async {
  await tester.tap(find.text('Toggle'));
  await tester.pump();
}

void main() {
  testWidgets('openAfter holds the opening, then it unfolds as usual', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const _Held(
        openAfter: AppDurations.durationFast,
        foldAfter: Duration.zero,
      ),
    );
    await toggle(tester);
    await tester.pump(AppDurations.durationFast * 0.9);
    expect(heightOf(tester), 0);
    expect(find.text('Inside'), findsNothing);

    await tester.pump(AppDurations.durationFast * 0.2);
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(heightOf(tester), greaterThan(0));
    await tester.pumpAndSettle();
    final full = heightOf(tester);
    expect(full, greaterThan(0));

    // No foldAfter: folding starts at once.
    await toggle(tester);
    await tester.pump(AppDurations.durationBase * 0.5);
    expect(heightOf(tester), lessThan(full));
  });

  testWidgets('foldAfter holds the folding', (tester) async {
    await pumpComponent(
      tester,
      const _Held(
        openAfter: Duration.zero,
        foldAfter: AppDurations.durationFast,
      ),
    );
    await toggle(tester);
    await tester.pumpAndSettle();
    final full = heightOf(tester);

    await toggle(tester);
    await tester.pump(AppDurations.durationFast * 0.9);
    expect(heightOf(tester), full);
    await tester.pumpAndSettle();
    expect(heightOf(tester), 0);
  });

  testWidgets('a change back before the wait is over calls it off', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const _Held(
        openAfter: AppDurations.durationFast,
        foldAfter: Duration.zero,
      ),
    );
    await toggle(tester);
    await tester.pump(AppDurations.durationFast * 0.5);
    await toggle(tester);
    await tester.pumpAndSettle();
    expect(heightOf(tester), 0);
    expect(find.text('Inside'), findsNothing);
  });

  testWidgets('with Reduce Motion on nothing waits', (tester) async {
    await pumpComponent(
      tester,
      const _Held(
        openAfter: AppDurations.durationFast,
        foldAfter: AppDurations.durationFast,
      ),
      reduceMotion: true,
    );
    await toggle(tester);
    await tester.pump(AppDurations.durationFast * 0.5);
    expect(find.text('Inside'), findsOneWidget);
    await tester.pumpAndSettle();
    final full = heightOf(tester);
    expect(full, greaterThan(0));

    await toggle(tester);
    await tester.pumpAndSettle();
    expect(heightOf(tester), 0);
  });
}
