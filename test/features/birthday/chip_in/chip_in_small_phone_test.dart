// bday-3, Part B: every chip-in screen holds on the smallest phone at the
// largest text size (Done when 7's "nothing is cut off", for this part's
// screens), and with Reduce Motion on the chip-in fills with the fast
// crossfade (Motion 33).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../../support/app_harness.dart' show largestTextScale;
import 'chip_in_kit.dart';

Finder field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(EditableText),
);

/// Taps [text], scrolling the page down to it first: at the largest text a
/// pinned button scrolls with the page, built only once it comes into view.
Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> pumpSmall(WidgetTester tester, ChipInWorld world, {String? at}) =>
    pumpChipIn(
      tester,
      world,
      at: at,
      width: 320,
      height: 568,
      textScale: largestTextScale,
    );

void main() {
  testWidgets('the plan\'s row holds', (tester) async {
    await pumpSmall(tester, ChipInWorld.priya());
    expect(tester.takeException(), isNull);
    expect(find.text('Gift chip-in'), findsOneWidget);
  });

  testWidgets('Start a chip-in holds, and its button stays reachable', (
    tester,
  ) async {
    await pumpSmall(tester, ChipInWorld());
    await tapText(tester, 'Start a chip-in');
    await tester.enterText(field('The gift'), 'Stand mixer');
    await tester.enterText(field('Target'), '220');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Start the chip-in');
    expect(tester.takeException(), isNull);
    expect(find.text('WHO’S IN · 0'), findsOneWidget);
  });

  testWidgets('the chip-in holds', (tester) async {
    await pumpSmall(tester, ChipInWorld.priya(), at: chipInPath);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Tess'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the pay sheet holds, through to the Paid state', (tester) async {
    final world = ChipInWorld.priya();
    await pumpSmall(tester, world, at: chipInPath);
    await tapText(tester, 'Chip in');
    expect(tester.takeException(), isNull);
    await tester.enterText(field('Your amount'), '30');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, 'Mark as paid');
    expect(tester.takeException(), isNull);
    expect(world.chipIns.calls, hasLength(1));
  });

  testWidgets('with Reduce Motion on the chip-in fills with one crossfade', (
    tester,
  ) async {
    final world = ChipInWorld.priya();
    await pumpChipIn(tester, world, at: chipInPath, reduceMotion: true);
    await tapText(tester, 'Chip in');
    await tester.enterText(field('Your amount'), '30');
    await tapText(tester, 'Mark as paid');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('\$170 of \$220 · \$50 to go'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });
}
