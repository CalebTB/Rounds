// bday-3, Part B: the plan's Gift chip-in row, Start a chip-in
// (V2BdayChipInNew), the chip-in (V2BdayChipIn) and its pay sheet
// (V2BdayChipInPay), light and dark, at the usual and the largest text
// size, as iPhone draws them. The full-screen board shots, with the plan
// page around the row, come with the join.
// Made and checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/chip_in/chip_in_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/real_font.dart';
import 'chip_in_kit.dart';

/// Opens the screen a shot draws, from where [pumpChipIn] left it.
typedef _Open = Future<void> Function(WidgetTester tester);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  final shots = <(String, ChipInWorld Function(), String?, _Open?)>[
    ('bday_chip_in_row', ChipInWorld.priya, null, null),
    (
      'bday_chip_in_new',
      ChipInWorld.new,
      null,
      (t) => _tap(t, 'Start a chip-in'),
    ),
    ('bday_chip_in', ChipInWorld.priya, chipInPath, null),
    (
      'bday_chip_in_pay',
      ChipInWorld.priya,
      chipInPath,
      (t) => _tap(t, 'Chip in'),
    ),
  ];

  for (final (theme, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
      for (final (shot, world, at, open) in shots) {
        final name = '$shot$size';
        testWidgets('$name ($theme) looks as its golden', (tester) async {
          await pumpChipIn(
            tester,
            world(),
            at: at,
            brightness: brightness,
            width: textScale == 1 ? 390 : 320,
            textScale: textScale,
          );
          await open?.call(tester);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$theme/$name.png'),
          );
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }
}
