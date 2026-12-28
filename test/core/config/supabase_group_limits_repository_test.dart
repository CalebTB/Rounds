// The group limits repository's request, against a stand-in for
// Supabase's REST API: it asks limits-1's `group_limits` for one group.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/config/supabase_group_limits_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;
  late SupabaseGroupLimitsRepository limits;

  setUp(() async {
    server = await FakePostgrest.start();
    limits = SupabaseGroupLimitsRepository(server.client);
  });
  tearDown(() => server.stop());

  test('asks group_limits for the group and reads its answer', () async {
    server.answer = (_) => (
      status: 200,
      body: {
        'has_plus': true,
        'any_emoji': true,
        'wish_links_max_count': 30,
        'poll_choices_max_count': 12,
        'poll_max_days': 10,
        'with_plus': {
          'wish_links_max_count': 30,
          'poll_choices_max_count': 12,
          'poll_max_days': 10,
        },
        'crew_chat': {
          'keep_days': null,
          'locked_before': null,
          'clears_at': null,
        },
        'event_chat': {
          'keep_days': 7,
          'month': {'keep_days': 30, 'warn_days': 3, 'ended_by': null},
        },
      },
    );

    final read = await limits.read('g1');

    expect(
      read,
      const GroupLimits(
        hasPlus: true,
        anyEmoji: true,
        wishLinksMaxCount: 30,
        pollChoicesMaxCount: 12,
        pollMaxDays: 10,
        crewChat: CrewChatKeep(),
        eventChat: EventChatKeep(
          keepDays: 7,
          month: EventChatMonth(keepDays: 30, warnDays: 3),
        ),
      ),
    );
    final request = server.seen.single;
    expect(request.method, 'POST');
    expect(request.target, 'rpc/group_limits');
    expect(request.body, {'group_id': 'g1'});
  });

  test('a refusal is an error, never the free limits: not a member', () async {
    server.answer = (_) => postgrestError('RD006');
    await expectLater(limits.read('g1'), throwsA(anything));
  });

  test('so is an answer that isn\'t the limits', () async {
    server.answer = (_) => (status: 200, body: {'has_plus': true});
    await expectLater(limits.read('g1'), throwsA(anything));
  });
}
