// Secret Santa's limits come from app_config, through the limits
// repository, read once; the app writes no number of its own.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/config/santa_limits.dart';
import 'package:rounds/core/config/supabase_limits_repository.dart';

import '../../support/fake_limits_repository.dart';
import '../../support/fake_postgrest.dart';

void main() {
  group('from app_config', () {
    late FakePostgrest server;

    setUp(() async => server = await FakePostgrest.start());
    tearDown(() => server.stop());

    test('reads the six Secret Santa limits', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'key': 'secret_santa_min_people', 'value': 3},
          {'key': 'secret_santa_budget_max_cents', 'value': 100000},
          {'key': 'wish_note_max_length', 'value': 500},
          {'key': 'wish_links_max_count', 'value': 10},
          {'key': 'wish_link_name_max_length', 'value': 60},
          {'key': 'wish_link_url_max_length', 'value': 2000},
        ],
      );

      final limits = await SupabaseLimitsRepository(
        server.client,
      ).santaLimits();

      expect(
        limits,
        const SantaLimits(
          minPeople: 3,
          budgetMaxCents: 100000,
          note: 500,
          links: 10,
          linkName: 60,
          linkUrl: 2000,
        ),
      );
      expect(limits.budgetMaxDollars, 1000);
      final request = server.seen.single;
      expect(request.target, 'app_config');
      expect(request.query['select'], 'key,value');
      expect(
        request.query['key'],
        'in.("secret_santa_min_people","secret_santa_budget_max_cents",'
        '"wish_note_max_length","wish_links_max_count",'
        '"wish_link_name_max_length","wish_link_url_max_length")',
      );
    });

    test('a missing limit is an error, never a number made up here', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'key': 'secret_santa_min_people', 'value': 3},
        ],
      );
      await expectLater(
        SupabaseLimitsRepository(server.client).santaLimits(),
        throwsStateError,
      );
    });
  });

  test('the screen reads them from the repository, once', () async {
    final limits = FakeLimitsRepository();
    final container = ProviderContainer(
      overrides: [limitsRepositoryProvider.overrideWithValue(limits)],
    );
    addTearDown(container.dispose);

    expect(await container.read(santaLimitsProvider.future), fakeSantaLimits);
    await container.read(santaLimitsProvider.future);
    expect(limits.santaReads, 1);
  });
}
