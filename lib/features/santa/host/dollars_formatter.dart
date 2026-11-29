import 'package:flutter/services.dart';

/// Keeps a gift limit to whole dollars as it is typed: digits only, no
/// leading zeros, shown as [shown] makes them ("$30"), the cursor at the
/// end. Empty stays empty, which is no gift limit.
class DollarsFormatter extends TextInputFormatter {
  DollarsFormatter(this.shown);

  /// The digits as the field shows them: `santaHostDollars`.
  final String Function(String digits) shown;

  /// The whole dollars' digits in [text], with no leading zeros, or empty
  /// when it has none.
  static String digitsIn(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = digitsIn(newValue.text);
    final text = digits.isEmpty ? '' : shown(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
