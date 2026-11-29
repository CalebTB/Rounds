import 'package:flutter/services.dart';

import '../../theme/theme.dart';

/// Shapes what reaches the code field into at most six digits, with the
/// caret after the last (Motion 4 · Code entry).
///
/// - Anything but a digit is dropped, so a pasted "482 913" or a code
///   offered by the keyboard with its words around it fills all six.
/// - A paste over digits already there takes the pasted code, not the
///   first six of both.
/// - While [locked] says so, as while the code is checked, nothing
///   changes.
/// - While [startsOver] says so, as just after a wrong code, the next key
///   starts again from the first box and a delete clears all six, as the
///   board's `press` and `del` do.
class CodeFormatter extends TextInputFormatter {
  CodeFormatter({required this.locked, required this.startsOver});

  final bool Function() locked;
  final bool Function() startsOver;

  static const _length = ComponentAmounts.codeDigits;
  static final _notDigit = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (locked()) return oldValue;
    final was = oldValue.text;
    final now = newValue.text;
    final added = _digits(
      now.startsWith(was) ? now.substring(was.length) : now,
    );
    final String code;
    if (startsOver()) {
      code = now.length < was.length ? '' : added;
    } else {
      final all = _digits(now);
      code = all.length > _length && added.length >= _length ? added : all;
    }
    final kept = code.length > _length ? code.substring(0, _length) : code;
    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(offset: kept.length),
    );
  }

  static String _digits(String text) => text.replaceAll(_notDigit, '');
}
