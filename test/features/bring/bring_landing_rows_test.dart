// The bring list's rows landing (Caleb, Dec 8: the list grows top down,
// Motion 15 · Add to a list): what is there at first simply shows, a new
// thing grows into place under the rest with a mint flash on the glide, a
// removed one folds away, and Reduce Motion gets the fast crossfade.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/bring/widgets/bring_landing_rows.dart';

import '../../core/widgets/harness.dart';

/// A stand-in row that keeps the flash its landing hands it.
class _Probe extends StatelessWidget {
  const _Probe(this.name, this.flashes, {super.key});

  final String name;
  final Map<String, Animation<double>?> flashes;

  @override
  Widget build(BuildContext context) {
    flashes[name] = BringLanding.flashOf(context);
    return SizedBox(height: AppSizes.rowMin, child: Text(name));
  }
}

void main() {
  final flashes = <String, Animation<double>?>{};

  Future<void> show(
    WidgetTester tester,
    List<String> names, {
    bool reduceMotion = false,
  }) => pumpComponent(
    tester,
    BringLandingRows(
      children: [
        for (final name in names) _Probe(name, flashes, key: ValueKey(name)),
      ],
    ),
    reduceMotion: reduceMotion,
  );

  double tall(WidgetTester tester) =>
      tester.getSize(find.byType(BringLandingRows)).height;
  double opacityOf(WidgetTester tester, String name) => tester
      .widget<Opacity>(
        find.ancestor(of: find.text(name), matching: find.byType(Opacity)),
      )
      .opacity;
  const row = AppSizes.rowMin + AppSpacing.space2;

  setUp(flashes.clear);

  testWidgets('what is there at first simply shows, unflashed', (tester) async {
    await show(tester, ['Pie', 'Ice']);
    expect(tall(tester), row * 2);
    expect(flashes['Pie'], isNull);
    expect(flashes['Ice'], isNull);
    expect(opacityOf(tester, 'Pie'), 1);
  });

  testWidgets('a new thing grows in under the rest, flashing mint', (
    tester,
  ) async {
    await show(tester, ['Pie']);
    await show(tester, ['Pie', 'Ice']);
    expect(tall(tester), row);
    expect(flashes['Ice']!.value, 1);

    // Halfway down the glide: part grown, still flashing.
    await tester.pump(AppDurations.durationSlow ~/ 2);
    expect(tall(tester), inExclusiveRange(row, row * 2));
    expect(flashes['Ice']!.value, 1);

    await tester.pumpAndSettle();
    expect(tall(tester), row * 2);
    expect(flashes['Ice']!.value, 0);
    // Top down: the new one lands last, under the rest.
    expect(
      tester.getTopLeft(find.text('Ice')).dy,
      greaterThan(tester.getTopLeft(find.text('Pie')).dy),
    );
    expect(flashes['Pie'], isNull);
  });

  testWidgets('a removed thing folds away, then is gone', (tester) async {
    await show(tester, ['Pie', 'Ice', 'Rolls']);
    await show(tester, ['Pie', 'Rolls']);
    // Still in its place while it folds.
    expect(find.text('Ice'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Ice')).dy,
      lessThan(tester.getTopLeft(find.text('Rolls')).dy),
    );
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(tall(tester), inExclusiveRange(row * 2, row * 3));

    await tester.pumpAndSettle();
    expect(find.text('Ice'), findsNothing);
    expect(tall(tester), row * 2);
  });

  testWidgets('a thing back before it has gone lands again', (tester) async {
    await show(tester, ['Pie', 'Ice']);
    await show(tester, ['Pie']);
    await tester.pump(AppDurations.durationBase ~/ 2);
    await show(tester, ['Pie', 'Ice']);
    await tester.pumpAndSettle();
    expect(find.text('Ice'), findsOneWidget);
    expect(tall(tester), row * 2);
  });

  testWidgets('at the end of a long list, it follows a new thing down; '
      'scrolled up, it stays put', (tester) async {
    final names = [for (var i = 0; i < 20; i++) 'Thing $i'];
    await show(tester, names);
    final at = tester.state<ScrollableState>(find.byType(Scrollable)).position;
    at.jumpTo(at.maxScrollExtent);
    await tester.pump();

    await show(tester, [...names, 'Pie']);
    await tester.pumpAndSettle();
    expect(at.pixels, at.maxScrollExtent);
    expect(find.text('Pie'), findsOneWidget);

    at.jumpTo(0);
    await tester.pump();
    await show(tester, [...names, 'Pie', 'Ice']);
    await tester.pumpAndSettle();
    expect(at.pixels, 0);
  });

  testWidgets('with Reduce Motion a new thing is there at once and fades in', (
    tester,
  ) async {
    await show(tester, ['Pie'], reduceMotion: true);
    await show(tester, ['Pie', 'Ice'], reduceMotion: true);
    expect(tall(tester), row * 2);
    expect(flashes['Ice'], isNull);

    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(opacityOf(tester, 'Ice'), inExclusiveRange(0, 1));
    await tester.pump(AppDurations.durationFast);
    expect(opacityOf(tester, 'Ice'), 1);
  });
}
