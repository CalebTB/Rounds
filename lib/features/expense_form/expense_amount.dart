import 'package:flutter/services.dart';

/// The amount as typed on the phone's own number keyboard (Motion 16):
/// dollars, then at most one decimal point and two digits after it. Kept
/// as text while it is typed, and read as whole cents ([centsOf]): never a
/// float.
abstract final class ExpenseAmount {
  /// [typed] in whole cents: "96" is 9600, "12.5" is 1250, "" and "." are
  /// 0.
  static int centsOf(String typed) {
    final dot = typed.indexOf('.');
    final whole = dot < 0 ? typed : typed.substring(0, dot);
    final part = dot < 0 ? '' : typed.substring(dot + 1);
    final dollars = whole.isEmpty ? 0 : int.parse(whole);
    final cents = part.isEmpty ? 0 : int.parse(part.padRight(2, '0'));
    return dollars * 100 + cents;
  }

  /// [cents] as it is typed back into the field when a cost is changed:
  /// 9600 is "96", 1250 is "12.50".
  static String typedOf(int cents) {
    final whole = cents ~/ 100;
    final rest = cents % 100;
    return rest == 0 ? '$whole' : '$whole.${rest.toString().padLeft(2, '0')}';
  }

  /// At most this many dollar digits, so the cents always fit in an
  /// `int`, even while the server's limit isn't known. Not a design value:
  /// `expense_amount_max_cents` is the limit people meet.
  static const _dollarDigitsMax = 15;

  static final _shape = RegExp('^\\d{0,$_dollarDigitsMax}(\\.\\d{0,2})?\$');

  /// Lets through only an amount up to [maxCents] (none while it isn't
  /// known): digits, one point, two digits after it. A comma, as some
  /// regions' keyboards have, is the point. A leading zero gives way to the
  /// next digit ("0" then "7" is "7"). Any other key is ignored and the
  /// amount stays as it was, as the board's own keypad does.
  static TextInputFormatter formatter({int? Function()? maxCents}) =>
      TextInputFormatter.withFunction((before, after) {
        var text = after.text.replaceAll(',', '.');
        if (text.length > 1 && text.startsWith('0') && text[1] != '.') {
          text = text.substring(1);
        }
        if (!_shape.hasMatch(text)) return before;
        final max = maxCents?.call();
        if (max != null && centsOf(text) > max) return before;
        return TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      });
}
