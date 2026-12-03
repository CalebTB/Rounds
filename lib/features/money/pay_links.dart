import 'package:flutter/foundation.dart';

/// One person's pay links (`profiles.venmo`, `cashapp`, `zelle`): how
/// friends pay them back. Rounds never moves money; Venmo and Cash App open
/// with the person and amount filled in, and Zelle copies its handle
/// (build notes, set 7). Each is null when not given.
///
/// Stored as the server keeps them: Venmo without a leading @, Cash App
/// without a leading $, Zelle a phone number or an email as typed.
@immutable
class PayLinks {
  const PayLinks({this.venmo, this.cashApp, this.zelle});

  /// Nobody's links: none given.
  const PayLinks.none() : venmo = null, cashApp = null, zelle = null;

  final String? venmo;
  final String? cashApp;
  final String? zelle;

  /// Whether none is given: Settle up and a member's profile say so in one
  /// line in place of the rows, and Add expense asks for them.
  bool get isEmpty => venmo == null && cashApp == null && zelle == null;

  /// Venmo's handle as shown: "@jordan-k".
  String? get venmoShown => venmo == null ? null : '@$venmo';

  /// Cash App's tag as shown: "$jordank".
  String? get cashAppShown => cashApp == null ? null : '\$$cashApp';

  /// Venmo's pay link for [amountCents], with [note] as what it is for. A
  /// web link, so it goes through `LinkOpener` and opens the app when it's
  /// installed (Caleb, Dec 1, decision 7).
  Uri? venmoPayLink(int amountCents, String note) => venmo == null
      ? null
      : Uri.https('venmo.com', '/u/$venmo', {
          'txn': 'pay',
          'amount': _dollars(amountCents),
          'note': note,
        });

  /// Cash App's pay link for [amountCents].
  Uri? cashAppPayLink(int amountCents) => cashApp == null
      ? null
      : Uri.https('cash.app', '/\$$cashApp/${_dollars(amountCents)}');

  /// Whole cents as dollars for a link: 1800 is "18", 1250 is "12.50".
  static String _dollars(int cents) {
    final whole = cents ~/ 100;
    final rest = cents % 100;
    return rest == 0 ? '$whole' : '$whole.${rest.toString().padLeft(2, '0')}';
  }

  @override
  bool operator ==(Object other) =>
      other is PayLinks &&
      other.venmo == venmo &&
      other.cashApp == cashApp &&
      other.zelle == zelle;

  @override
  int get hashCode => Object.hash(venmo, cashApp, zelle);

  @override
  String toString() => 'PayLinks($venmo, $cashApp, $zelle)';
}
