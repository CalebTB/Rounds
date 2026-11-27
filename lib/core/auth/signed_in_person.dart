/// The signed-in account, as features see it.
///
/// Only the account id: names and birthdays live in `profiles` from
/// Sprint 1, keyed by this id.
class SignedInPerson {
  const SignedInPerson({required this.id});

  /// The Supabase auth user id.
  final String id;

  @override
  bool operator ==(Object other) => other is SignedInPerson && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
