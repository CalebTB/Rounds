/// Whether this phone has asked a person for their pay links when they
/// added a cost with none saved (MvpExpensePayLinks; Sprint 10). It asks
/// once per person on a phone: "Save and add expense" and "Not now" both
/// count as asked.
///
/// Kept on the phone through `shared_preferences`, like Allow
/// notifications (`NotifyAskStore`), so a reinstall asks again.
abstract interface class PayLinksAskStore {
  /// Whether [personId] has been asked on this phone.
  Future<bool> asked(String personId);

  /// Records that [personId] was asked, so the sheet doesn't show again.
  Future<void> markAsked(String personId);

  /// Forgets that [personId] was asked, when they sign out or delete their
  /// account (Settings, Sprint 11), so the next sign-in asks afresh.
  Future<void> forget(String personId);
}
