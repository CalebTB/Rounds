// The app icon repository's requests, against a stand-in for Supabase's
// REST API: it asks plus-1's `group_has_plus` once for each group and
// keeps the groups it says yes for.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/app_icon/supabase_app_icon_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;
  late SupabaseAppIconRepository icons;

  setUp(() async {
    server = await FakePostgrest.start();
    icons = SupabaseAppIconRepository(server.client);
  });
  tearDown(() => server.stop());

  test('asks group_has_plus for each group and keeps the yeses', () async {
    server.answer = (request) =>
        (status: 200, body: (request.body as Map)['group_id'] == 'g2');
    final withPlus = await icons.groupsWithPlus(['g1', 'g2', 'g3']);

    expect(withPlus, {'g2'});
    expect(server.seen, hasLength(3));
    expect(
      server.seen.every((request) => request.target == 'rpc/group_has_plus'),
      isTrue,
    );
    expect(
      {for (final request in server.seen) (request.body as Map)['group_id']},
      {'g1', 'g2', 'g3'},
    );
  });

  test('with no groups, asks nothing', () async {
    expect(await icons.groupsWithPlus(const []), isEmpty);
    expect(server.seen, isEmpty);
  });

  test('a refusal is an error, never a "no"', () async {
    server.answer = (_) =>
        (status: 401, body: {'code': '42501', 'message': 'permission denied'});
    await expectLater(icons.groupsWithPlus(['g1']), throwsA(anything));
  });
}
