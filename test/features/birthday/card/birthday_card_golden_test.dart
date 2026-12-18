// bday-1, Part D: the envelope and the card on the fake, light and dark,
// on the everyday phone and on the smallest phone at the largest text
// size, as iPhone draws them: the envelope at rest (V2BdayEnvelope), the
// card's top once Motion 49 has landed (V2BdayCardOpen) and its end with
// Say thanks (V2BdayCardThanks). The full-screen board shots, over Home,
// come with the join.
// Made and checked on Linux only, like the board shots:
//   flutter test --update-goldens test/features/birthday/card/birthday_card_golden_test.dart
@TestOn('linux')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/card/birthday_card_page.dart';

import '../../../support/app_harness.dart'
    show Phone, everydayPhone, largestTextScale, smallestPhone;
import '../../../support/fake_birthday_repository.dart';
import '../../../support/real_font.dart';
import 'card_kit.dart';

/// Loads the app's own display font, Bricolage Grotesque, from the font
/// file the app bundles: the greeting is drawn in it. Tests don't load the
/// app's fonts by themselves, so without this it is drawn in squares.
Future<void> _loadDisplayFont() async {
  final file = File('design/system/fonts/BricolageGrotesque-Variable.ttf');
  final loader = FontLoader('Bricolage Grotesque')
    ..addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
  await loader.load();
}

/// Where in the card a golden stops.
enum _Stop { envelope, card, end }

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
    await _loadDisplayFont();
  });

  for (final (theme, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    for (final (size, Phone phone, textScale) in [
      ('', everydayPhone, 1.0),
      ('-largest', smallestPhone, largestTextScale),
    ]) {
      for (final (stop, board) in [
        (_Stop.envelope, 'birthday_envelope'),
        (_Stop.card, 'birthday_card'),
        (_Stop.end, 'birthday_card_end'),
      ]) {
        final name = '$board$size';
        testWidgets('$name ($theme) looks as its golden', (tester) async {
          await pumpUnderCard(
            tester,
            birthdays: FakeBirthdayRepository.priya(
              caller: () => BdayPeople.priya,
            ),
            brightness: brightness,
            phone: phone,
            textScale: textScale,
          );
          unawaited(
            const BirthdayCardOpener().open(
              underCard(tester),
              BdayPeople.priyaPlan,
            ),
          );
          await tester.pumpAndSettle();
          if (stop != _Stop.envelope) {
            // At the largest text size the envelope's window scrolls.
            if (textScale > 1) {
              await tester.scrollUntilVisible(
                find.text(words.birthdayEnvelopeOpen),
                200,
                scrollable: find.byType(Scrollable).last,
              );
              await tester.pumpAndSettle();
            }
            await tester.tap(find.text(words.birthdayEnvelopeOpen));
            await tester.pumpAndSettle();
          }
          if (stop == _Stop.end) {
            await tester.scrollUntilVisible(
              find.text(words.birthdayCardSayThanks),
              200,
              scrollable: find
                  .descendant(
                    of: find.byType(BirthdayCardPage),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            );
            await tester.pumpAndSettle();
          }
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$theme/$name.png'),
          );
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }
}
