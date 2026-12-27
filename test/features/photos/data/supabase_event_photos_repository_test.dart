// Reading photos on Supabase, against a stand-in server: what is asked, and
// how the answers read (photos-1 Part A).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/data/supabase_event_photos_repository.dart';

import '../../../support/fake_postgrest.dart';

const _event = '30000000-0000-4000-8000-000000000001';
const _group = '20000000-0000-4000-8000-000000000001';
const _sam = '00000000-0000-4000-8000-000000000001';

Map<String, Object?> _row(String id) => {
  'id': id,
  'user_id': _sam,
  'width': 2048,
  'height': 1536,
  'is_cover': false,
  'free': false,
  'uploaded_at': '2026-10-17T21:42:00+00:00',
};

Matcher _failsAs(EventPhotoFailureKind kind) => throwsA(
  isA<EventPhotoFailure>().having((failure) => failure.kind, 'kind', kind),
);

void main() {
  late FakePostgrest server;
  late SupabaseEventPhotosRepository photos;

  setUp(() async {
    server = await FakePostgrest.start();
    photos = SupabaseEventPhotosRepository(server.client);
  });
  tearDown(() => server.stop());

  test('an event\'s photos are the finished ones, newest first, less those '
      'the person reported', () async {
    server.answer = (request) => (
      status: 200,
      body: request.target == 'reports'
          ? [
              {'photo_id': 'b'},
            ]
          : [
              for (final id in ['a', 'b', 'c'])
                {..._row(id), 'event_id': _event},
            ],
    );
    final read = await photos.photos(_event);
    expect([for (final photo in read) photo.id], ['a', 'c']);
    expect(read.first.userId, _sam);
    expect(read.first.addedAt, DateTime.utc(2026, 10, 17, 21, 42));
    expect(read.first.path, '$_event/a.jpg');
    expect(read.first.smallPath, '$_event/a.small.jpg');
    final asked = server.seen.singleWhere(
      (one) => one.target == 'event_photos',
    );
    expect(asked.query['event_id'], 'eq.$_event');
    expect(asked.query['uploaded_at'], 'not.is.null');
    expect(asked.query['order'], 'uploaded_at.desc.nullslast,id.asc.nullslast');
  });

  test('a cover added without Rounds+ is one of the event\'s photos only '
      'while the group has it', () async {
    for (final (state, expected) in [
      ('none', ['a']),
      ('lapsed', ['a']),
      ('active', ['a', 'free']),
      ('grace', ['a', 'free']),
    ]) {
      server.answer = (request) => (
        status: 200,
        body: switch (request.target) {
          'reports' => const <Object>[],
          'events' => {'group_id': _group},
          'rpc/group_plus' => {'state': state, 'until': null},
          _ => [
            {..._row('a'), 'event_id': _event},
            {..._row('free'), 'event_id': _event, 'free': true},
          ],
        },
      );
      final read = await photos.photos(_event);
      expect([for (final photo in read) photo.id], expected, reason: state);
    }
    expect(
      server.seen.lastWhere((one) => one.target == 'rpc/group_plus').body,
      {'group_id': _group},
    );
  });

  test('the covers are one call, each by its event, less a photo the person '
      'reported', () async {
    server.answer = (request) => (
      status: 200,
      body: request.target == 'reports'
          ? [
              {'photo_id': 'b'},
            ]
          : [
              {'id': 'a', 'event_id': _event},
              {'id': 'b', 'event_id': _group},
            ],
    );
    expect(await photos.covers(), {_event: 'a'});
    final asked = server.seen.singleWhere(
      (one) => one.target == 'event_photos',
    );
    expect(asked.query['is_cover'], 'eq.true');
    expect(asked.query['uploaded_at'], 'not.is.null');
  });

  test(
    'the album is one call, each event with its start as it was set',
    () async {
      Map<String, Object?> event(String title, {String? at, String? on}) => {
        'event_id': _event,
        'title': title,
        'starts_at': at,
        'starts_on': on,
        'photo_count': 12,
        'photos': [_row('a')],
      };
      server.answer = (_) => (
        status: 200,
        body: [
          event('Cabin', at: '2027-01-16T18:00:00+00:00'),
          event('Hike', on: '2026-12-31'),
          event('Poll'),
        ],
      );
      final album = await photos.album(_group);
      expect(server.seen.single.target, 'rpc/photo_album');
      expect(server.seen.single.body, {'group_id': _group});
      expect(
        [for (final event in album.events) event.start],
        [
          StartsAt(DateTime.utc(2027, 1, 16, 18)),
          const StartsOn(CalendarDay(2026, 12, 31)),
          null,
        ],
      );
      expect(album.photoCount, 36);
      expect(album.events.first.newest.single.eventId, _event);
    },
  );

  test('a group may add photos while its pass is on, its days of grace '
      'included', () async {
    for (final (state, expected) in [
      ('none', PhotosPassState.never),
      ('active', PhotosPassState.on),
      ('grace', PhotosPassState.on),
      ('lapsed', PhotosPassState.lapsed),
    ]) {
      server.answer = (_) => (
        status: 200,
        body: {'state': state, 'until': '2027-03-03T06:00:00+00:00'},
      );
      final pass = await photos.pass(_group);
      expect(pass.state, expected);
      expect(
        pass.endedAt,
        state == 'lapsed' ? DateTime.utc(2027, 3, 3, 6) : null,
      );
    }
    expect(server.seen.last.target, 'rpc/group_plus');
  });

  test(
    'links are asked for together, and a file that is gone is left out',
    () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'path': 'e/a.jpg',
            'signedURL': '/object/sign/event-photos/e/a.jpg?token=t',
            'error': null,
          },
          {
            'path': 'e/b.jpg',
            'signedURL': null,
            'error': 'Either the object does not exist',
          },
        ],
      );
      final links = await photos.links(['e/a.jpg', 'e/b.jpg']);
      expect(links.keys, ['e/a.jpg']);
      expect(
        links.values.single.path,
        endsWith('/object/sign/event-photos/e/a.jpg'),
      );
      final asked = server.seen.single;
      expect(asked.uri.path, '/storage/v1/object/sign/event-photos');
      expect((asked.body! as Map)['paths'], ['e/a.jpg', 'e/b.jpg']);
      expect((asked.body! as Map)['expiresIn'], 6 * 60 * 60);
    },
  );

  test('a refusal and no answer are told apart', () async {
    server.answer = (_) => postgrestError('RD006');
    await expectLater(
      photos.pass(_group),
      _failsAs(EventPhotoFailureKind.refused),
    );
    server.answer = (_) => (
      status: 400,
      body: {'statusCode': '404', 'error': 'not_found', 'message': 'gone'},
    );
    await expectLater(
      photos.file('e/a.jpg'),
      _failsAs(EventPhotoFailureKind.notFound),
    );
    await server.goOffline();
    for (final read in [
      () => photos.photos(_event),
      () => photos.album(_group),
      () => photos.file('e/a.jpg'),
    ]) {
      await expectLater(read(), _failsAs(EventPhotoFailureKind.offline));
    }
  });
}
