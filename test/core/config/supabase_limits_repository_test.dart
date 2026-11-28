import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/config/supabase_limits_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;

  setUp(() async => server = await FakePostgrest.start());
  tearDown(() => server.stop());

  test('reads both name limits from app_config', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'display_name_max_length', 'value': 40},
        {'key': 'group_name_max_length', 'value': 32},
      ],
    );

    final limits = await SupabaseLimitsRepository(server.client).nameLimits();

    expect(limits, const NameLimits(firstName: 40, groupName: 32));
    final request = server.seen.single;
    expect(request.target, 'app_config');
    expect(request.query['select'], 'key,value');
    expect(
      request.query['key'],
      'in.("display_name_max_length","group_name_max_length")',
    );
  });

  test('a missing limit is an error, never a number made up here', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'key': 'display_name_max_length', 'value': 40},
      ],
    );
    await expectLater(
      SupabaseLimitsRepository(server.client).nameLimits(),
      throwsStateError,
    );
  });
}
