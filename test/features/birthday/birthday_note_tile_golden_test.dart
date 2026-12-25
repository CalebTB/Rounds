// bday-1, Part G: the tilted note as V2BdayCard and V2BdayCardOpen draw
// it, in each tint, light and dark, as iPhone draws it. Signing (Part C)
// and the card (Part D) draw it; their board shots come with the join.
// Made and checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/birthday_note_tile_golden_test.dart
@TestOn('linux')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/notes/birthday_note_look.dart';
import 'package:rounds/features/birthday/notes/birthday_note_tile.dart';

import '../../support/fake_birthday_repository.dart';
import '../../support/real_font.dart';
import 'birthday_kit.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  // The card's first four notes in V2BdayCardOpen's looks: coral, mint,
  // plain and sunny, turned both ways.
  final notes = Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space4,
    children: [
      for (final (note, look) in [
        (priyaCardNotes[0], BirthdayNoteLook.coralBack),
        (priyaCardNotes[1], BirthdayNoteLook.mintForward),
        (priyaCardNotes[4], BirthdayNoteLook.plainBack),
        (priyaCardNotes[6], BirthdayNoteLook.sunnyForward),
      ])
        BirthdayNoteTile(note: note, look: look),
    ],
  );

  for (final (theme, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    for (final (size, textScale) in [('', 1.0), ('-largest', 2.0)]) {
      final name = 'birthday_notes$size';
      testWidgets('$name ($theme) looks as its golden', (tester) async {
        await pumpBirthday(
          tester,
          notes,
          brightness: brightness,
          width: textScale == 1 ? 390 : 320,
          textScale: textScale,
        );
        await expectLater(
          find.byType(ListView),
          matchesGoldenFile('goldens/$theme/$name.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
