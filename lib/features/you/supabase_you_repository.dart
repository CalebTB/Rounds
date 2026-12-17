import 'package:supabase_flutter/supabase_flutter.dart';

import 'you_profile.dart';
import 'you_repository.dart';

/// Your own profile in the `profiles` table, and the server functions that
/// read and write what nobody can select: your birth year, the birthday
/// reminders switch and your photo's path.
///
/// It names its columns: nobody has the select privilege on `birth_year`,
/// so `select *` is refused.
class SupabaseYouRepository implements YouRepository {
  SupabaseYouRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'profiles';

  /// Postgres's code for a value a check refused, which PostgREST passes
  /// on as the error's code.
  static const _checkViolation = '23514';

  /// Read as a list of at most one, not `.maybeSingle()`, so a refused
  /// read keeps its SQLSTATE (Sprint 4, decision 12).
  @override
  Future<YouProfile> profile(String personId) => _guard(() async {
    final rows = await _client
        .from(_table)
        .select('id, display_name, birth_month, birth_day, avatar_url')
        .eq('id', personId)
        .limit(1);
    if (rows.isEmpty) throw const YouFailure(YouProblem.unreachable);
    final row = rows.first;
    return YouProfile(
      firstName: row['display_name'] as String,
      birthMonth: row['birth_month'] as int?,
      birthDay: row['birth_day'] as int?,
      photoPath: row['avatar_url'] as String?,
    );
  });

  @override
  Future<int?> birthYear() => _guard(() => _client.rpc<int?>('my_birth_year'));

  @override
  Future<bool> birthdayRemindersOn() => _guard(
    () async => await _client.rpc<bool?>('birthday_reminders_on') ?? true,
  );

  @override
  Future<void> save(String personId, YouChanges changes) => _guard(
    () => _client
        .from(_table)
        .update({
          'display_name': changes.firstName,
          'birth_month': changes.birthMonth,
          'birth_day': changes.birthDay,
          'birth_year': changes.birthYear,
          'birthday_reminders': changes.birthdayReminders,
        })
        .eq('id', personId),
  );

  @override
  Future<void> setPhoto(String? path) => _guard(
    () => _client.rpc<void>('set_profile_photo', params: {'photo_path': path}),
  );

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on YouFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw YouFailure(
        error.code == _checkViolation
            ? YouProblem.refused
            : YouProblem.unreachable,
      );
    } on Exception {
      throw const YouFailure(YouProblem.unreachable);
    }
  }
}
