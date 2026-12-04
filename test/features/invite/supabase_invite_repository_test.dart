// The invite repository against a stand-in for Supabase's REST API: that
// it asks invite_preview with the code, how each status's row is read,
// and how a refusal, no connection and no answer become problems.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/invite_repository.dart';
import 'package:rounds/features/invite/supabase_invite_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_postgrest.dart';

const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';

Matcher failsWith(InviteProblem problem) =>
    throwsA(isA<InviteFailure>().having((f) => f.problem, 'problem', problem));

/// A row as invite_preview answers it, every column null but [given].
Map<String, Object?> row(Map<String, Object?> given) => {
  'status': null,
  'group_id': null,
  'group_name': null,
  'group_photo_path': null,
  'inviter_first_name': null,
  'inviter_photo_path': null,
  'member_count': null,
  'faces': null,
  'next_event_title': null,
  'next_event_starts_at': null,
  'next_event_starts_on': null,
  'next_event_time_zone': null,
  'next_event_place_name': null,
  ...given,
};

Map<String, Object?> live({Map<String, Object?> plan = const {}}) => row({
  'status': 'live',
  'group_id': usuals,
  'group_name': 'The Usuals',
  'group_photo_path': '$usuals/photo.jpg',
  'inviter_first_name': 'Jordan',
  'inviter_photo_path': 'jordan/face.jpg',
  'member_count': 8,
  'faces': [
    {'first_name': 'Jordan', 'photo_path': 'jordan/face.jpg'},
    {'first_name': 'Priya', 'photo_path': null},
    {'first_name': 'Sam', 'photo_path': null},
  ],
  ...plan,
});

void main() {
  late FakePostgrest server;
  late SupabaseInviteRepository invites;

  setUp(() async {
    server = await FakePostgrest.start();
    invites = SupabaseInviteRepository(server.client);
  });
  tearDown(() => server.stop());

  test('asks invite_preview with the code', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        row({'status': 'unknown'}),
      ],
    );
    await invites.preview('K7Q2XM');
    final request = server.seen.single;
    expect(request.target, 'rpc/invite_preview');
    expect(request.body, {'code': 'K7Q2XM'});
  });

  group('a live code', () {
    test('reads the group, the inviter, the count and the faces', () async {
      server.answer = (_) => (status: 200, body: [live()]);
      final preview = await invites.preview('K7Q2XM') as InviteLive;
      expect(preview.groupId, usuals);
      expect(preview.groupName, 'The Usuals');
      expect(preview.inviterName, 'Jordan');
      expect(preview.memberCount, 8);
      expect(
        [for (final f in preview.faces) f.firstName],
        ['Jordan', 'Priya', 'Sam'],
      );
      expect(preview.nextEvent, isNull);
    });

    test('reads a timed plan as a moment, with its place', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          live(
            plan: {
              'next_event_title': 'Friendsgiving',
              'next_event_starts_at': '2026-11-28T23:00:00+00:00',
              'next_event_time_zone': 'America/Chicago',
              'next_event_place_name': 'Jordan’s',
            },
          ),
        ],
      );
      final plan = (await invites.preview('K7Q2XM') as InviteLive).nextEvent!;
      expect(plan.title, 'Friendsgiving');
      expect(plan.startsAt, DateTime.utc(2026, 11, 28, 23));
      expect(plan.startsOn, isNull);
      expect(plan.place, 'Jordan’s');
    });

    test('reads a day-only plan as its day, with no place', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          live(
            plan: {
              'next_event_title': 'Cabin weekend',
              'next_event_starts_on': '2026-12-12',
            },
          ),
        ],
      );
      final plan = (await invites.preview('K7Q2XM') as InviteLive).nextEvent!;
      expect(plan.startsAt, isNull);
      expect(plan.startsOn, DateTime.utc(2026, 12, 12));
      expect(plan.place, isNull);
    });

    test('a group with no faces reads none', () async {
      server.answer = (_) =>
          (status: 200, body: [live()..['faces'] = <Object>[]]);
      final preview = await invites.preview('K7Q2XM') as InviteLive;
      expect(preview.faces, isEmpty);
    });
  });

  test('an expired code keeps only who made it', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        row({'status': 'expired', 'inviter_first_name': 'Jordan'}),
      ],
    );
    final preview = await invites.preview('W4H9JC');
    expect(preview, isA<InviteExpired>());
    expect((preview as InviteExpired).inviterName, 'Jordan');
  });

  test('an expired code whose maker is gone has no name', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        row({'status': 'expired'}),
      ],
    );
    final preview = await invites.preview('W4H9JC') as InviteExpired;
    expect(preview.inviterName, isNull);
  });

  test('a code no invite has is unknown', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        row({'status': 'unknown'}),
      ],
    );
    expect(await invites.preview('ZZZZZZ'), isA<InviteUnknown>());
  });

  test('RD046 is too many tries', () async {
    server.answer = (_) =>
        postgrestError('RD046', message: 'too_many_preview_tries');
    await expectLater(
      invites.preview('K7Q2XM'),
      failsWith(InviteProblem.tooManyTries),
    );
  });

  test('any other server error is unreachable', () async {
    server.answer = (_) => postgrestError('XX000', status: 500);
    await expectLater(
      invites.preview('K7Q2XM'),
      failsWith(InviteProblem.unreachable),
    );
  });

  test('no connection is unreachable', () async {
    await server.goOffline();
    await expectLater(
      invites.preview('K7Q2XM'),
      failsWith(InviteProblem.unreachable),
    );
  });

  test('no answer in time is unreachable', () async {
    // A server that takes the request and never answers it.
    final silent = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final held = <HttpRequest>[];
    silent.listen(held.add);
    final client = SupabaseClient(
      'http://${silent.address.host}:${silent.port}',
      'test-publishable-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(() async {
      await silent.close(force: true);
      await client.dispose();
    });
    final slow = SupabaseInviteRepository(
      client,
      // Any short wait stands in for the ten seconds.
      giveUpAfter: LoadingTiming.quietFor,
    );
    await expectLater(
      slow.preview('K7Q2XM'),
      failsWith(InviteProblem.unreachable),
    );
    expect(held, hasLength(1));
  });
}
