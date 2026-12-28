// Themes piece 1, Part C: what the app asks the server for, against a
// stand-in for Supabase's REST API, and the copy the phone keeps.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/group_theme/group_theme_memory.dart';
import 'package:rounds/features/group_theme/prefs_group_theme_memory.dart';
import 'package:rounds/features/group_theme/supabase_group_theme_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_postgrest.dart';

void main() {
  group('the server', () {
    late FakePostgrest server;
    late SupabaseGroupThemeRepository themes;

    setUp(() async {
      server = await FakePostgrest.start();
      themes = SupabaseGroupThemeRepository(server.client);
    });
    tearDown(() => server.stop());

    test('reads every group\'s pick, and one this version doesn\'t know as '
        'the app\'s own look', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'group_id': 'g1', 'theme': 'ocean'},
          {'group_id': 'g2', 'theme': 'original'},
          {'group_id': 'g3', 'theme': 'one from a later version'},
        ],
      );
      expect(await themes.read(), {
        'g1': GroupTheme.ocean,
        'g2': GroupTheme.original,
        'g3': GroupTheme.original,
      });
      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.target, 'group_themes');
      expect(request.query['select'], 'group_id,theme');
    });

    test('picks through set_group_theme, by the theme\'s id', () async {
      server.answer = (_) => (status: 204, body: null);
      await themes.set('g1', GroupTheme.sunset);
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/set_group_theme');
      expect(request.body, {'group_id': 'g1', 'theme': 'sunset'});
    });

    test('a refusal is an error', () async {
      server.answer = (_) => postgrestError('RD105');
      await expectLater(
        themes.set('g1', GroupTheme.ocean),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('the phone\'s copy', () {
    const memory = PrefsGroupThemeMemory();
    const themes = {'g1': GroupTheme.ocean, 'g2': GroupTheme.mono};

    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> expectKept(KeptGroupThemes kept) async {
      final read = await memory.read();
      expect(read.personId, kept.personId);
      expect(read.themes, kept.themes);
    }

    test('is nothing until something is kept', () async {
      await expectKept(noKeptGroupThemes);
    });

    test('is one person\'s at a time', () async {
      await memory.keep('sam', themes);
      await expectKept((personId: 'sam', themes: themes));
      await memory.keep('jordan', const {'g1': GroupTheme.ocean});
      await expectKept((
        personId: 'jordan',
        themes: const {'g1': GroupTheme.ocean},
      ));
    });

    test(
      'is forgotten for the person it is kept for, and nobody else',
      () async {
        await memory.keep('sam', themes);
        await memory.forget('jordan');
        await expectKept((personId: 'sam', themes: themes));
        await memory.forget('sam');
        await expectKept(noKeptGroupThemes);
      },
    );

    test('one this version can\'t read is no copy', () async {
      for (final text in ['', '[]', '{"person": 4}', '{"person": "sam"}']) {
        SharedPreferences.setMockInitialValues({
          PrefsGroupThemeMemory.key: text,
        });
        await expectKept(noKeptGroupThemes);
      }
    });
  });
}
