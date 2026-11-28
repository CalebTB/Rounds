import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

/// Stops a field at [max] characters as the server counts them, in code
/// points, so whatever fits in the field fits on the server: an emoji made
/// of several code points counts as several. Only whole characters are
/// kept, so nothing is cut in half.
///
/// Like Flutter's own length limit once composing ends
/// (`MaxLengthEnforcement.truncateAfterCompositionEnds`): a full field
/// refuses more typing, nothing is cut while the keyboard is still
/// composing, and anything else that runs over (a long paste, a paste over
/// a selection, or a word the keyboard has just finished composing) is cut
/// short to fit.
class MaxCodePointsFormatter extends TextInputFormatter {
  const MaxCodePointsFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    // Typing into a field that is exactly full, with nothing selected and
    // nothing being composed, changes nothing.
    if (oldValue.text.runes.length == max &&
        oldValue.selection.isCollapsed &&
        !oldValue.composing.isValid) {
      return oldValue;
    }
    if (newValue.composing.isValid) return newValue;
    return _cut(newValue);
  }

  /// [value] cut to the whole characters that fit, its selection kept
  /// inside what is left. Nothing is being composed by now.
  TextEditingValue _cut(TextEditingValue value) {
    final kept = StringBuffer();
    var used = 0;
    for (final character in value.text.characters) {
      final size = character.runes.length;
      if (used + size > max) break;
      kept.write(character);
      used += size;
    }
    final text = kept.toString();
    final selection = value.selection;
    return TextEditingValue(
      text: text,
      selection: selection.isValid
          ? selection.copyWith(
              baseOffset: math.min(selection.baseOffset, text.length),
              extentOffset: math.min(selection.extentOffset, text.length),
            )
          : TextSelection.collapsed(offset: text.length),
    );
  }
}
