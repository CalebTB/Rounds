// The field's length limit, edit by edit, as the keyboard sends them: it
// counts code points as the server does, keeps whole characters, and lets
// the keyboard finish composing before it cuts.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/text_field/max_code_points.dart';

const limit = MaxCodePointsFormatter(5);

TextEditingValue typed(
  String text, {
  TextSelection? selection,
  TextRange composing = TextRange.empty,
}) => TextEditingValue(
  text: text,
  selection: selection ?? TextSelection.collapsed(offset: text.length),
  composing: composing,
);

void main() {
  test('what fits goes through as it is', () {
    final next = typed('Alex');
    expect(limit.formatEditUpdate(typed('Ale'), next), next);
  });

  test('typing into a full field changes nothing', () {
    final full = typed('Alexa');
    expect(limit.formatEditUpdate(full, typed('Alexan')), full);
  });

  test('a paste that is too long is cut short to fit', () {
    final next = limit.formatEditUpdate(typed('Al'), typed('Alexander'));
    expect(next.text, 'Alexa');
    expect(next.selection, const TextSelection.collapsed(offset: 5));
  });

  test('a paste over a selection in a full field is cut short, not '
      'refused', () {
    final full = typed(
      'Alexa',
      selection: const TextSelection(baseOffset: 1, extentOffset: 4),
    );
    final pasted = typed(
      'AJordana',
      selection: const TextSelection.collapsed(offset: 7),
    );
    final next = limit.formatEditUpdate(full, pasted);
    expect(next.text, 'AJord');
    expect(next.selection, const TextSelection.collapsed(offset: 5));
  });

  test('nothing is cut while the keyboard is still composing', () {
    final composing = typed(
      'Alexand',
      composing: const TextRange(start: 0, end: 7),
    );
    expect(limit.formatEditUpdate(typed('Ale'), composing), composing);
  });

  test('once composing ends over the limit, the word is cut to fit', () {
    final composing = typed(
      'Alexand',
      composing: const TextRange(start: 0, end: 7),
    );
    final next = limit.formatEditUpdate(composing, typed('Alexand'));
    expect(next.text, 'Alexa');
    expect(next.composing, TextRange.empty);
    expect(next.selection, const TextSelection.collapsed(offset: 5));
  });

  test('an emoji counts as its code points, and is kept whole or not at '
      'all', () {
    // A family emoji is one character on screen and five code points.
    final next = limit.formatEditUpdate(typed('Al'), typed('Al👨‍👩‍👧'));
    expect(next.text, 'Al');
    final fits = limit.formatEditUpdate(typed(''), typed('👨‍👩‍👧'));
    expect(fits.text, '👨‍👩‍👧');
  });
}
