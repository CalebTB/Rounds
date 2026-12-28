// The three steps on Supabase, against a stand-in server: what is asked,
// and what each answer means (photos-1 Part A).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_store.dart';
import 'package:rounds/features/photos/data/supabase_event_photo_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _event = '30000000-0000-4000-8000-000000000001';
const _photo = '10000000-0000-4000-8000-000000000001';

typedef _Seen = ({String method, String path, List<int> body});

/// Answers as Supabase would, and keeps what it was sent as bytes: the
/// shared `FakePostgrest` reads every body as text, which a photo isn't.
class _Server {
  _Server._(this._server) {
    _server.listen((request) async {
      final body = await request.expand((part) => part).toList();
      seen.add((method: request.method, path: request.uri.path, body: body));
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer));
      await request.response.close();
    });
  }

  static Future<_Server> start() async =>
      _Server._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _server;
  final seen = <_Seen>[];
  int status = 200;
  Object? answer;

  late final client = SupabaseClient(
    'http://${_server.address.host}:${_server.port}',
    'test-publishable-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  Future<void> close() => _server.close(force: true);
}

Matcher _failsAs(EventPhotoFailureKind kind) => throwsA(
  isA<EventPhotoFailure>().having((failure) => failure.kind, 'kind', kind),
);

void main() {
  late _Server server;
  late SupabaseEventPhotoStore store;

  setUp(() async {
    server = await _Server.start();
    store = SupabaseEventPhotoStore(server.client);
  });
  tearDown(() async {
    await server.client.dispose();
    await server.close();
  });

  Future<void> upload({bool small = false}) => store.upload(
    eventId: _event,
    photoId: _photo,
    small: small,
    jpeg: Uint8List.fromList([0xff, 0xd8, 0xff, 0x00, 0x80]),
  );

  test(
    'start, finish, remove and the cover call their server functions',
    () async {
      await store.start(
        eventId: _event,
        photoId: _photo,
        width: 2048,
        height: 1536,
        forCover: true,
      );
      await store.finish(_photo);
      await store.remove(_photo);
      await store.setCover(eventId: _event, photoId: _photo);
      await store.setCover(eventId: _event, photoId: null);
      expect(
        [
          for (final one in server.seen)
            {one.path: jsonDecode(utf8.decode(one.body))},
        ],
        [
          {
            '/rest/v1/rpc/start_event_photo': {
              'event_id': _event,
              'photo_id': _photo,
              'width': 2048,
              'height': 1536,
              'for_cover': true,
            },
          },
          {
            '/rest/v1/rpc/finish_event_photo': {'photo_id': _photo},
          },
          {
            '/rest/v1/rpc/remove_event_photo': {'photo_id': _photo},
          },
          {
            '/rest/v1/rpc/set_event_cover': {
              'event_id': _event,
              'photo_id': _photo,
            },
          },
          {
            '/rest/v1/rpc/set_event_cover': {
              'event_id': _event,
              'photo_id': null,
            },
          },
        ],
      );
    },
  );

  test('an upload is a new file under the server\'s name for it, as JPEG, '
      'byte for byte', () async {
    server.answer = {'Key': 'k', 'Id': 'i'};
    await upload();
    await upload(small: true);
    expect(
      [for (final one in server.seen) (one.method, one.path)],
      [
        ('POST', '/storage/v1/object/event-photos/$_event/$_photo.jpg'),
        ('POST', '/storage/v1/object/event-photos/$_event/$_photo.small.jpg'),
      ],
    );
    final sent = latin1.decode(server.seen.first.body);
    expect(sent, contains('image/jpeg'));
    expect(sent, contains(latin1.decode([0xff, 0xd8, 0xff, 0x00, 0x80])));
  });

  test('a file that is there already counts as uploaded', () async {
    server
      ..status = 400
      ..answer = {
        'statusCode': '409',
        'error': 'Duplicate',
        'message': 'The resource already exists',
      };
    await upload();
  });

  test('a file Storage\'s rules refuse has lost its place', () async {
    server
      ..status = 400
      ..answer = {
        'statusCode': '403',
        'error': 'Unauthorized',
        'message': 'new row violates row-level security policy',
      };
    await expectLater(upload(), _failsAs(EventPhotoFailureKind.placeLost));
  });

  test('any other answer from Storage is a refusal', () async {
    server
      ..status = 400
      ..answer = {'statusCode': '413', 'error': 'x', 'message': 'too large'};
    await expectLater(upload(), _failsAs(EventPhotoFailureKind.refused));
  });

  test('no answer at all is offline', () async {
    await server.close();
    await expectLater(upload(), _failsAs(EventPhotoFailureKind.offline));
    await expectLater(
      store.finish(_photo),
      _failsAs(EventPhotoFailureKind.offline),
    );
  });

  test('each code the server raises has its own meaning', () async {
    server.status = 400;
    for (final (code, kind) in [
      ('RD001', EventPhotoFailureKind.notFound),
      ('RD007', EventPhotoFailureKind.notFound),
      ('RD015', EventPhotoFailureKind.cancelled),
      ('RD056', EventPhotoFailureKind.notYours),
      ('RD047', EventPhotoFailureKind.tooMany),
      ('RD100', EventPhotoFailureKind.needsPlus),
      ('RD101', EventPhotoFailureKind.full),
      ('RD102', EventPhotoFailureKind.notFound),
      ('RD103', EventPhotoFailureKind.refused),
      ('RD104', EventPhotoFailureKind.notYours),
      ('23505', EventPhotoFailureKind.placeLost),
      ('23514', EventPhotoFailureKind.refused),
    ]) {
      server.answer = {'code': code, 'message': 'm'};
      await expectLater(store.finish(_photo), _failsAs(kind), reason: code);
    }
  });

  test('a file\'s name is the one event_photo_path writes', () {
    expect(
      eventPhotoPath(eventId: _event, photoId: _photo, small: false),
      '$_event/$_photo.jpg',
    );
    expect(
      eventPhotoPath(eventId: _event, photoId: _photo, small: true),
      '$_event/$_photo.small.jpg',
    );
  });
}
