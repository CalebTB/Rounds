// The local Supabase stack, for tests tagged local_stack: the seed's test
// people signed in through the real stand-in sign-in, each with the real
// repositories on their own real SupabaseClient.
//
// Only this computer's stack, and only its publishable key. The address,
// the key and the test inbox (Mailpit) come from `supabase status`;
// anything else is refused, so a test here never reaches the live project
// and never bypasses row-level security.
import 'dart:convert';
import 'dart:io';

import 'package:rounds/core/auth/stand_in/stand_in_auth.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/crew/supabase_crew_repository.dart';
import 'package:rounds/features/events/supabase_events_repository.dart';
import 'package:rounds/features/profile/supabase_profile_repository.dart';
import 'package:rounds/features/santa/data/supabase_santa_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The seven test people's shared password on the local stack only, as
/// `supabase/seed.sql` names it. The live project's is different, and
/// never in the repo.
const localTestPeoplePassword = 'test-person-local';

/// One test person signed in on the local stack, with the app's real
/// repositories.
class LocalPerson {
  LocalPerson(this.person, this.client)
    : profiles = SupabaseProfileRepository(client),
      crew = SupabaseCrewRepository(client),
      events = SupabaseEventsRepository(client),
      santa = SupabaseSantaRepository(client);

  final TestPerson person;

  /// For the few requests no repository makes: reading a table whole, or
  /// asking for a column nobody may read.
  final SupabaseClient client;
  final SupabaseProfileRepository profiles;
  final SupabaseCrewRepository crew;
  final SupabaseEventsRepository events;
  final SupabaseSantaRepository santa;

  String get id => person.id;
}

/// The running local stack.
class LocalStack {
  LocalStack._(this.url, this.publishableKey, this.mailpitUrl);

  /// Finds the stack through `supabase status`, run in the project folder.
  /// Fails, saying how to start it, when it isn't running.
  static Future<LocalStack> find() async {
    final ProcessResult status;
    try {
      status = await Process.run('supabase', [
        'status',
        '--output',
        'json',
      ], workingDirectory: Directory.current.path);
    } on ProcessException catch (error) {
      throw StateError(
        'The Supabase CLI could not be run ($error). '
        'Install it, then run supabase start.',
      );
    }
    if (status.exitCode != 0) {
      throw StateError(
        'The local Supabase stack is not running. Run supabase start.\n'
        '${status.stderr}',
      );
    }
    // Only the address and the publishable key are kept. The status also
    // lists keys that bypass row-level security; they are never read.
    final all = jsonDecode(status.stdout as String) as Map<String, dynamic>;
    final url = all['API_URL'] as String? ?? '';
    final key = all['PUBLISHABLE_KEY'] as String? ?? '';
    final mailpit = all['MAILPIT_URL'] as String? ?? '';
    for (final address in [url, if (mailpit.isNotEmpty) mailpit]) {
      final host = Uri.tryParse(address)?.host;
      if (host != '127.0.0.1' && host != 'localhost') {
        throw StateError(
          'Not the local stack: "$address". Only this computer.',
        );
      }
    }
    if (!key.startsWith('sb_publishable_')) {
      throw StateError('supabase status gave no publishable key.');
    }
    return LocalStack._(url, key, mailpit);
  }

  final String url;

  /// The local stack's publishable key: the anon role, under row-level
  /// security, as the app's own key is.
  final String publishableKey;

  /// The local stack's test inbox, where Supabase Auth's emails land.
  /// Empty when `local_smtp` is off in `supabase/config.toml`.
  final String mailpitUrl;

  final _clients = <SupabaseClient>[];

  SupabaseClient _newClient({GotrueAsyncStorage? pkceStorage}) {
    final client = SupabaseClient(
      url,
      publishableKey,
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: pkceStorage,
      ),
    );
    _clients.add(client);
    return client;
  }

  /// A signed-out client set up as the app's is for the emailed code: the
  /// PKCE flow, with somewhere to keep its verifier (the app keeps it in
  /// the phone's preferences; this keeps it in memory).
  SupabaseClient emailClient() => _newClient(pkceStorage: _MemoryStorage());

  /// [person] signed in on a client of their own, as the "Sign in as" list
  /// signs them in.
  Future<LocalPerson> signInAs(TestPerson person) async {
    final client = _newClient();
    await StandInAuth(
      client.auth,
      password: localTestPeoplePassword,
    ).signInAs(person);
    final signedIn = client.auth.currentUser?.id;
    if (signedIn != person.id) {
      throw StateError(
        '${person.firstName} signed in as $signedIn, not ${person.id}. '
        'Run supabase db reset to load the seed.',
      );
    }
    return LocalPerson(person, client);
  }

  /// A client nobody is signed in on: the anon role.
  SupabaseClient signedOut() => _newClient();

  Future<void> close() async {
    for (final client in _clients) {
      await client.dispose();
    }
  }
}

class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
}
