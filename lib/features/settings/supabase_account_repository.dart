import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_repository.dart';
import 'settings_call.dart';

/// The account on Supabase: `delete_account` removes everything on the
/// server and the sign-in account itself, or refuses the group's owner
/// with `RD022`.
class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> deleteAccount() =>
      settingsCall(() => _client.rpc<void>('delete_account'));
}
