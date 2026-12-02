import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show TextEditingController;

import '../../core/theme/theme.dart';
import '../money/money_repository.dart';
import '../money/pay_links.dart';

/// The three pay links as typed (MvpPay, MvpExpensePayLinks), and their
/// save. Pay links in setup and Add expense's sheet both fill one.
///
/// Venmo and Cash App take letters, digits, - and _, as the server keeps
/// them for a link, with a leading @ or $ as people write them; the server
/// strips that, and so does [links]. Any other key is refused as it is
/// typed ([handleFormatter]), so there is nothing to mark wrong. Zelle is a
/// phone number or an email, as typed.
class PayLinksForm extends ChangeNotifier {
  PayLinksForm();

  final venmo = TextEditingController();
  final cashApp = TextEditingController();
  final zelle = TextEditingController();

  bool _saving = false;
  bool _disposed = false;

  /// True while [save] runs.
  bool get saving => _saving;

  /// What is typed, as the server keeps it: each trimmed, Venmo without its
  /// @ and Cash App without its $, and null when empty.
  PayLinks get links => PayLinks(
    venmo: _handle(venmo.text, '@'),
    cashApp: _handle(cashApp.text, r'$'),
    zelle: _given(zelle.text),
  );

  /// Whether nothing is typed in any of the three.
  bool get isEmpty => links.isEmpty;

  static String? _handle(String typed, String mark) {
    final trimmed = typed.trim();
    return _given(
      trimmed.startsWith(mark) ? trimmed.substring(mark.length) : trimmed,
    );
  }

  static String? _given(String typed) {
    final trimmed = typed.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Saves [links] through [money], giving up after
  /// `LoadingTiming.giveUpAfter`. Returns whether it saved; what is typed
  /// stays either way. A second call while one runs returns false.
  Future<bool> save(MoneyRepository money) async {
    if (_saving) return false;
    _saving = true;
    _notify();
    try {
      await money.setPayLinks(links).timeout(LoadingTiming.giveUpAfter);
      return true;
    } on Object {
      return false;
    } finally {
      _saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    venmo.dispose();
    cashApp.dispose();
    zelle.dispose();
    super.dispose();
  }
}

/// Lets through only a Venmo or Cash App handle: an optional leading
/// [mark] (@ or $), then letters, digits, - and _. A key that would make
/// anything else is ignored and the field stays as it was.
TextInputFormatter handleFormatter(String mark) {
  final allowed = RegExp('^${RegExp.escape(mark)}?[A-Za-z0-9_-]*\$');
  return TextInputFormatter.withFunction(
    (before, after) => allowed.hasMatch(after.text) ? after : before,
  );
}
