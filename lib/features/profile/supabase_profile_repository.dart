import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_draft.dart';
import 'profile_repository.dart';

/// Profiles in the `profiles` table.
///
/// It names its columns: nobody has the select privilege on `birth_year`,
/// so `select *` is refused.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'profiles';

  /// Postgres's codes, which PostgREST passes on as the error's code.
  static const _uniqueViolation = '23505';
  static const _checkViolation = '23514';

  /// Read as a list of at most one, not `.maybeSingle()`: postgrest-dart
  /// replaces an error on such a read with one whose code is the HTTP
  /// status, so a refused read's SQLSTATE would be lost (Sprint 4,
  /// decision 12).
  ///
  /// A row with no birthday, made on the website (Sprint 18), isn't one
  /// yet: the month and day are set together or both null.
  @override
  Future<bool> hasProfile(String personId) async {
    final rows = await _client
        .from(_table)
        .select('id, birth_month')
        .eq('id', personId)
        .limit(1);
    return rows.isNotEmpty && rows.first['birth_month'] != null;
  }

  /// Inserts the row, and when it is already there, updates it. Both send
  /// nothing back.
  ///
  /// Not an upsert: PostgREST's upsert sets every column it sends,
  /// including `id`, and reads each one back through `excluded`, so it
  /// needs the update privilege on `id` and the select privilege on
  /// `birth_year`. Nobody has either.
  @override
  Future<void> saveProfile(String personId, ProfileDraft profile) async {
    final fields = {
      'display_name': profile.firstName,
      'birth_month': profile.birthMonth,
      'birth_day': profile.birthDay,
      'birth_year': profile.birthYear,
    };
    try {
      try {
        await _client.from(_table).insert({'id': personId, ...fields});
      } on PostgrestException catch (error) {
        if (error.code != _uniqueViolation) rethrow;
        await _client.from(_table).update(fields).eq('id', personId);
      }
    } on PostgrestException catch (error) {
      throw ProfileSaveFailure(
        error.code == _checkViolation
            ? ProfileSaveProblem.refused
            : ProfileSaveProblem.unreachable,
      );
    } on Exception {
      throw const ProfileSaveFailure(ProfileSaveProblem.unreachable);
    }
  }
}
