/// The signed-in account, as features see it.
///
/// The account id and the email it signs in with: names and birthdays
/// live in `profiles` from Sprint 1, keyed by this id. Two are the same
/// person when their ids are.
class SignedInPerson {
  const SignedInPerson({required this.id, this.email});

  /// The Supabase auth user id.
  final String id;

  /// The address the account signs in with, as Settings' footer shows it
  /// (Sprint 11), or null when the account has none.
  final String? email;

  @override
  bool operator ==(Object other) => other is SignedInPerson && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
