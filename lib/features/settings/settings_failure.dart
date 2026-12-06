/// Why a Settings request didn't go through, told apart by the server's
/// SQLSTATE alone.
enum SettingsFailureKind {
  /// No answer: no connection, or the request failed on its way.
  unreachable,

  /// The group's owner can't delete their account until they give the
  /// group to someone else (`RD022`).
  ownerMustTransfer,

  /// Nobody is signed in (`RD001`).
  signedOut,

  /// Any other refusal, or an answer that can't be read.
  refused,

  /// They closed Apple's sheet before Delete account (Sprint 15): nothing
  /// was removed, and it is no error to tell them about.
  appleCancelled,
}

class SettingsFailure implements Exception {
  const SettingsFailure(this.kind);

  final SettingsFailureKind kind;

  @override
  String toString() => 'SettingsFailure(${kind.name})';
}

/// The failure a server [code] means.
SettingsFailureKind settingsFailureKindForCode(String? code) => switch (code) {
  'RD022' => SettingsFailureKind.ownerMustTransfer,
  'RD001' => SettingsFailureKind.signedOut,
  _ => SettingsFailureKind.refused,
};
