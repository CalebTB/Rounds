import 'package:flutter/foundation.dart';

/// A code on its way: the tidied address it went to, and when, by the
/// `Clock`. Check your email counts its resend wait from [at].
///
/// It travels in Check your email's route as its query ([query],
/// [fromQuery]), which the router keeps as it follows the session, where a
/// route's `extra` is lost.
@immutable
class CodeSent {
  const CodeSent({required this.email, required this.at});

  final String email;
  final DateTime at;

  static const _emailKey = 'email';
  static const _atKey = 'sent';

  Map<String, String> get query => {
    _emailKey: email,
    _atKey: '${at.microsecondsSinceEpoch}',
  };

  /// The code [query] names, or null when it names none.
  static CodeSent? fromQuery(Map<String, String> query) {
    final email = query[_emailKey];
    final at = int.tryParse(query[_atKey] ?? '');
    if (email == null || email.isEmpty || at == null) return null;
    return CodeSent(email: email, at: DateTime.fromMicrosecondsSinceEpoch(at));
  }

  @override
  bool operator ==(Object other) =>
      other is CodeSent && other.email == email && other.at == at;

  @override
  int get hashCode => Object.hash(email, at);

  @override
  String toString() => 'CodeSent($email, $at)';
}
