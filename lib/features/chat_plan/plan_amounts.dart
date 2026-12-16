import 'plan_span.dart';

/// Finds the amount in a message (Chat piece 4, Builds 2): "$40",
/// "$40.50", "$1,200", "40 dollars", "40 bucks". A number with no dollar
/// sign or word is not an amount ("8 people"). Returns the first, in cents,
/// or null for none or for nothing at all ("$0").
Found<int>? findAmount(String text) {
  Found<int>? first;
  for (final pattern in [_dollarSign, _dollarWord]) {
    for (final match in pattern.allMatches(text)) {
      final cents = _cents(match[1]!, match[2]);
      if (cents == null || cents == 0) continue;
      if (first == null || match.start < first.span.start) {
        first = (value: cents, span: spanOf(match));
      }
      break;
    }
  }
  return first;
}

/// "$40", "$ 40", "$1,200", "$40.5", "$40.50".
final _dollarSign = RegExp(
  r'\$\s?(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d{1,2}))?(?!\d)',
);

/// "40 dollars", "40.50 bucks", "40 usd".
final _dollarWord = RegExp(
  r'(?<![\d.,$])(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d{1,2}))?\s*'
  r'(?:dollars?|bucks|usd)\b',
  caseSensitive: false,
);

int? _cents(String whole, String? fraction) {
  final dollars = int.tryParse(whole.replaceAll(',', ''));
  if (dollars == null) return null;
  final cents = fraction == null ? 0 : int.parse(fraction.padRight(2, '0'));
  return dollars * 100 + cents;
}
