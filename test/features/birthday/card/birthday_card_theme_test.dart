// Themes piece 1, Part B (Builds 2): on the opened card's plum, the name
// and the coral confetti are `accent-on-primary`: coral in the app's own
// look, and in a group's theme the accent that reads on its plum.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/card/card_confetti.dart';
import 'package:rounds/features/birthday/card/card_hero.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../theme/worn_theme.dart';
import 'card_kit.dart';

Future<void> _open(
  WidgetTester tester, {
  GroupTheme theme = GroupTheme.original,
  Brightness brightness = Brightness.light,
}) async {
  await pumpUnderCard(
    tester,
    birthdays: FakeBirthdayRepository.priya(caller: () => BdayPeople.priya),
    theme: theme,
    brightness: brightness,
  );
  unawaited(
    const BirthdayCardOpener().open(underCard(tester), BdayPeople.priyaPlan),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(words.birthdayEnvelopeOpen));
  await tester.pumpAndSettle();
}

/// The colour of "Priya" in the greeting.
Color? _name(WidgetTester tester) {
  final greeting = tester.widget<RichText>(
    find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText() == 'Happy birthday,\nPriya',
    ),
  );
  final spans = (greeting.text as TextSpan).children!.single as TextSpan;
  return spans.children!
      .whereType<TextSpan>()
      .singleWhere((span) => span.text == 'Priya')
      .style
      ?.color;
}

/// The colours of the confetti behind the greeting.
Set<Color?> _confetti(WidgetTester tester) => {
  for (final box in tester.widgetList<DecoratedBox>(
    find.descendant(
      of: find.descendant(
        of: find.byType(CardHero),
        matching: find.byType(CardConfetti),
      ),
      matching: find.byType(DecoratedBox),
    ),
  ))
    (box.decoration as BoxDecoration).color,
};

void main() {
  for (final brightness in Brightness.values) {
    final own = brightness == Brightness.light
        ? AppColors.light
        : AppColors.dark;

    testWidgets('in the app\'s own ${brightness.name} look the name and '
        'the confetti are coral, as they shipped', (tester) async {
      await _open(tester, brightness: brightness);
      expect(own.accentOnPrimary, own.coral);
      expect(_name(tester), own.coral);
      expect(_confetti(tester), contains(own.coral));
    });

    for (final theme in groupThemes) {
      testWidgets('in ${theme.name} ${brightness.name} the name and the '
          'coral confetti are its accent on primary', (tester) async {
        await _open(tester, theme: theme, brightness: brightness);
        final c = GroupThemeColors.of(theme, brightness);
        // Every theme sets its own: its accent alone would not read here.
        expect(c.accentOnPrimary, isNot(c.coral));
        expect(_name(tester), c.accentOnPrimary);
        expect(_confetti(tester), contains(c.accentOnPrimary));
        expect(_confetti(tester), isNot(contains(c.coral)));
      });
    }
  }
}
