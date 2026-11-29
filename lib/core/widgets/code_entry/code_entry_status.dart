/// Where a sign-in code stands, as the screen knows it (Motion 4 · Code
/// entry; MvpCode, MvpCodeWrong, MvpCodeExpired).
///
/// Empty, typing and filled aren't statuses: `AppCodeEntry` draws them
/// from the digits typed.
enum CodeEntryStatus {
  /// Being typed: the box for the next digit is marked.
  entering,

  /// All six are in and the screen is checking them. Keys do nothing; the
  /// keyboard stays up.
  checking,

  /// The code didn't match. The digits stay, ringed in `danger`, and the
  /// row shakes once. The next key starts again from the first box.
  wrong,

  /// The code matched: the boxes turn mint, one after another, and the
  /// keyboard goes down.
  accepted,

  /// The code can't be typed, as when it has expired (MvpCodeExpired): the
  /// boxes are empty on a `fill` ground and take no keys.
  unavailable,
}
