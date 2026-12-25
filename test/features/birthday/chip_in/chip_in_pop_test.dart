// bday-3, Part B (Caleb, Dec 18): the amount sits on one line with its
// "of $220" line, and the chip-in pops, with the card's confetti, when it
// fills to its target while it is open. Never when it opens already full,
// never on the plan's row, and never with Reduce Motion on.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/card/card_confetti.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_motion.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_pop.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_providers.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_row.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_models.dart';

import '../../../support/app_harness.dart' show largestTextScale;
import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_chip_in_repository.dart';
import 'chip_in_kit.dart';

Finder field(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(EditableText),
);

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

/// Priya's chip-in with Caleb's $80 already in: $220 of $220.
ChipInWorld fullWorld() {
  final world = ChipInWorld.priya();
  world.chipIns.chipIns[BdayPeople.priyaPlan] = priyaChipIn(
    shares: [
      ...priyaChipInShares,
      ChipInShare(
        personId: BdayPeople.caleb,
        name: BdayPeople.names[BdayPeople.caleb]!,
        amountCents: 8000,
        paidAt: DateTime(2026, 12, 6),
      ),
    ],
  );
  return world;
}

/// Pumps frame by frame through everything the chip-in plays once the pay
/// sheet closes, and says how many times the confetti came into view.
Future<int> confettiShown(WidgetTester tester) async {
  final frame = AppDurations.durationPress;
  final run =
      AppDurations.durationBase * 3 +
      AppDurations.durationSlow +
      AppDurations.durationFast * 2;
  var shown = 0;
  var showing = false;
  for (var at = Duration.zero; at < run; at += frame) {
    await tester.pump(frame);
    final now = find.byType(CardConfetti).evaluate().isNotEmpty;
    if (now && !showing) shown++;
    showing = now;
    expect(tester.takeException(), isNull);
  }
  await tester.pumpAndSettle();
  return shown;
}

/// Chips in the $80 still to go and closes the pay sheet with Done.
Future<void> fillIt(WidgetTester tester) async {
  await tapText(tester, 'Chip in');
  await tester.enterText(field('Your amount'), '80');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tapText(tester, 'Mark as paid');
  await tester.ensureVisible(find.text('Done'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Done'));
}

void main() {
  testWidgets('the amount and its line read as one line', (tester) async {
    await pumpChipIn(tester, fullWorld(), at: chipInPath);
    expect(find.text('\$220 of \$220'), findsOneWidget);
  });

  testWidgets('filling it while it is open pops once', (tester) async {
    final world = ChipInWorld.priya();
    await pumpChipIn(tester, world, at: chipInPath);
    await fillIt(tester);
    expect(await confettiShown(tester), 1);
    expect(find.text('\$220 of \$220'), findsOneWidget);
    expect(find.byType(CardConfetti), findsNothing);
    // Nothing more plays after it.
    await tester.pump(AppDurations.durationSlow);
    expect(find.byType(CardConfetti), findsNothing);
  });

  testWidgets('the bar grows to full like a progress bar, not at once', (
    tester,
  ) async {
    await pumpChipIn(tester, ChipInWorld.priya(), at: chipInPath);
    double bar() => tester
        .widget<FractionallySizedBox>(
          find.descendant(
            of: find.byType(ChipInPop),
            matching: find.byType(FractionallySizedBox),
          ),
        )
        .widthFactor!;
    const before = 140 / 220;
    expect(bar(), closeTo(before, 0.001));
    await fillIt(tester);
    // The new total is in, but the bar waits for the sheet to go…
    await tester.pump();
    await tester.pump(chipInFillsAfter ~/ 2);
    expect(bar(), closeTo(before, 0.001));
    // …then grows through the middle…
    await tester.pump(chipInFillsAfter ~/ 2 + chipInBarGrows ~/ 2);
    expect(bar(), greaterThan(before + 0.01));
    expect(bar(), lessThan(0.95));
    // …and ends full.
    await tester.pump(chipInBarGrows);
    expect(bar(), closeTo(1, 0.001));
    await tester.pumpAndSettle();
  });

  testWidgets('a chip-in that opens already full doesn\'t pop', (tester) async {
    await pumpChipIn(tester, fullWorld(), at: chipInPath);
    expect(find.byType(CardConfetti), findsNothing);
  });

  testWidgets('more in that doesn\'t reach the target doesn\'t pop', (
    tester,
  ) async {
    await pumpChipIn(tester, ChipInWorld.priya(), at: chipInPath);
    await tapText(tester, 'Chip in');
    await tester.enterText(field('Your amount'), '30');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapText(tester, 'Mark as paid');
    await tester.tap(find.text('Done'));
    // It still grows to the new total rather than jumping (Caleb, Dec 18):
    // frame by frame it passes through the totals in between.
    final between = <double>{};
    for (
      var at = Duration.zero;
      at < chipInFillsAfter * 2 + chipInBarGrows;
      at += AppDurations.durationPress
    ) {
      await tester.pump(AppDurations.durationPress);
      final shown = tester
          .widget<FractionallySizedBox>(
            find.descendant(
              of: find.byType(ChipInPop),
              matching: find.byType(FractionallySizedBox),
            ),
          )
          .widthFactor!;
      if (shown > 140 / 220 + 0.001 && shown < 170 / 220 - 0.001) {
        between.add(shown);
      }
    }
    expect(between.length, greaterThan(3));
    expect(await confettiShown(tester), 0);
    expect(find.text('\$170 of \$220 · \$50 to go'), findsOneWidget);
  });

  testWidgets('the plan\'s row doesn\'t pop when the chip-in fills', (
    tester,
  ) async {
    final world = ChipInWorld.priya();
    await pumpChipIn(tester, world);
    expect(find.byType(ChipInRow), findsOneWidget);
    world.chipIns.chipIns[BdayPeople.priyaPlan] =
        fullWorld().chipIns.chipIns[BdayPeople.priyaPlan]!;
    ProviderScope.containerOf(
      tester.element(find.byType(ChipInRow)),
    ).invalidate(chipInProvider(BdayPeople.priyaPlan));
    expect(await confettiShown(tester), 0);
  });

  testWidgets('with Reduce Motion on it fills with no pop', (tester) async {
    await pumpChipIn(
      tester,
      ChipInWorld.priya(),
      at: chipInPath,
      reduceMotion: true,
    );
    await fillIt(tester);
    expect(await confettiShown(tester), 0);
    expect(find.text('\$220 of \$220'), findsOneWidget);
  });

  testWidgets('the one line and the pop hold on the smallest phone at the '
      'largest text', (tester) async {
    await pumpChipIn(
      tester,
      ChipInWorld.priya(),
      at: chipInPath,
      width: 320,
      height: 568,
      textScale: largestTextScale,
    );
    expect(tester.takeException(), isNull);
    await fillIt(tester);
    expect(await confettiShown(tester), 1);
    expect(tester.takeException(), isNull);
    expect(find.text('\$220 of \$220'), findsOneWidget);
  });
}
