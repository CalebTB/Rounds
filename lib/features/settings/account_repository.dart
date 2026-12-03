/// The signed-in person's account on the server. Only this knows how it
/// is deleted.
abstract interface class AccountRepository {
  /// Deletes the account: the profile is scrubbed, the rest removed, the
  /// person leaves their group and the sign-in account goes (Sprint 11,
  /// decision 3). Throws a `SettingsFailure`: `ownerMustTransfer` for the
  /// group's owner, `unreachable` when nothing was removed for want of an
  /// answer.
  Future<void> deleteAccount();
}
