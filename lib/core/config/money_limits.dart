import 'package:flutter/foundation.dart';

/// Money's limits, from `app_config` (Sprint 10): the largest cost, in
/// whole cents ([amountMaxCents], `expense_amount_max_cents`), what it was
/// for's most characters ([noteMaxLength], `expense_note_max_length`), and
/// a pay link's ([payLinkMaxLength], `pay_link_max_length`), counted as the
/// server counts them, in code points. The app writes no number of its own.
@immutable
class MoneyLimits {
  const MoneyLimits({
    required this.amountMaxCents,
    required this.noteMaxLength,
    required this.payLinkMaxLength,
  });

  final int amountMaxCents;
  final int noteMaxLength;
  final int payLinkMaxLength;

  @override
  bool operator ==(Object other) =>
      other is MoneyLimits &&
      other.amountMaxCents == amountMaxCents &&
      other.noteMaxLength == noteMaxLength &&
      other.payLinkMaxLength == payLinkMaxLength;

  @override
  int get hashCode =>
      Object.hash(amountMaxCents, noteMaxLength, payLinkMaxLength);

  @override
  String toString() =>
      'MoneyLimits($amountMaxCents cents, $noteMaxLength characters, '
      '$payLinkMaxLength a link)';
}
