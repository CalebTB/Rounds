// The queue photos go to their event through (photos-1 Part A): order, how
// many at once, offline, failing, giving up, and signing out.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/ids/id_maker_provider.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/data/photo_upload.dart';
import 'package:rounds/features/photos/data/photo_uploads.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_id_maker.dart';
import '../../../support/fake_online_status.dart';
import '../../home/home_support.dart' show jordan, sam;
import '../../../support/fake_event_photo_store.dart';

const event = 'dinner';

/// Every step of a photo that goes straight through.
List<String> allSteps(String id) => [
  'start $id',
  'upload $id small',
  'upload $id photo',
  'finish $id',
];

class _Phone {
  _Phone({FakeAuth? auth, bool online = true, List<String> ids = const []})
    : auth = auth ?? FakeAuth.signedInAs(sam),
      online = FakeOnlineStatus(online: online) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(this.auth),
        onlineStatusProvider.overrideWithValue(this.online),
        idMakerProvider.overrideWithValue(FakeIdMaker(ids)),
        eventPhotoStoreProvider.overrideWithValue(store),
        photoShrinkerProvider.overrideWithValue(shrinker),
      ],
    );
    addTearDown(container.dispose);
    container.listen(photoUploadsProvider, (_, _) {});
    queue.landed.listen((photo) => landed.add(photo.photoId));
  }

  final FakeAuth auth;
  final FakeOnlineStatus online;
  final store = FakeEventPhotoStore();
  final shrinker = FakePhotoShrinker();
  final landed = <String>[];
  late final ProviderContainer container;

  PhotoUploads get queue => container.read(photoUploadsProvider.notifier);
  List<PhotoUpload> get shown => container.read(photoUploadsProvider);
  List<PhotoUploadStep> get steps => [for (final one in shown) one.step];

  Future<void> settle() => pumpEventQueue();
}

Future<Uint8List> photo() async => Uint8List.fromList([1, 2, 3]);

void main() {
  test('a photo is made smaller, given a place, uploaded small copy first, '
      'and shown to everyone; then it leaves the queue', () async {
    final phone = _Phone(ids: ['key', 'a']);
    await phone.settle();
    expect(phone.queue.add(event, [photo]), ['key']);
    expect(phone.steps, [PhotoUploadStep.shrinking]);
    await phone.settle();
    expect(phone.store.steps, allSteps('a'));
    expect(phone.landed, ['a']);
    expect(phone.shown, isEmpty);
  });

  test('photos go two at a time, in the order they were picked', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b', 'k3', 'c']);
    await phone.settle();
    final hold = phone.store.holds['start a'] = Completer<void>();
    phone.store.holds['start b'] = hold;
    phone.queue.add(event, [photo, photo, photo]);
    await phone.settle();
    expect(phone.steps, [
      PhotoUploadStep.uploading,
      PhotoUploadStep.uploading,
      PhotoUploadStep.waiting,
    ]);
    expect(phone.store.steps, ['start a', 'start b']);
    expect(phone.shown.first.preview, [1], reason: 'the small copy');

    hold.complete();
    await phone.settle();
    expect(phone.landed, unorderedEquals(['a', 'b', 'c']));
    expect(phone.landed.last, 'c');
  });

  group('a photo that waits its turn', () {
    test('is made smaller ahead of it, so its tile has its picture, and '
        'isn\'t made smaller again when its turn comes', () async {
      final phone = _Phone(ids: ['k1', 'a', 'k2', 'b', 'k3', 'c']);
      await phone.settle();
      var read = 0;
      Future<Uint8List> counted() {
        read++;
        return photo();
      }

      final hold = phone.store.holds['start a'] = Completer<void>();
      phone.store.holds['start b'] = hold;
      phone.queue.add(event, [counted, counted, counted]);
      await phone.settle();
      expect(phone.steps.last, PhotoUploadStep.waiting);
      expect(phone.shown.last.preview, [1], reason: 'the small copy');
      expect(phone.store.steps, isNot(contains('start c')));

      hold.complete();
      await phone.settle();
      expect(phone.landed, hasLength(3));
      expect(read, 3);
      expect(phone.shrinker.shrunk, 3);
    });

    test('one at a time, so the phone never holds more than one waiting '
        'photo at its full size', () async {
      final phone = _Phone(
        ids: ['k1', 'a', 'k2', 'b', 'k3', 'c', 'k4', 'd', 'k5', 'e'],
      );
      await phone.settle();
      final opened = <String>[];
      final third = Completer<Uint8List>();
      Future<Uint8List> Function() named(
        String name, [
        Completer<Uint8List>? held,
      ]) => () {
        opened.add(name);
        return held?.future ?? photo();
      };

      final hold = phone.store.holds['start a'] = Completer<void>();
      phone.store.holds['start b'] = hold;
      phone.queue.add(event, [
        named('a'),
        named('b'),
        named('c', third),
        named('d'),
        named('e'),
      ]);
      await phone.settle();
      expect(opened, ['a', 'b', 'c']);
      expect(phone.shown[2].preview, isNull);

      third.complete(Uint8List.fromList([7, 8]));
      await phone.settle();
      expect(opened, ['a', 'b', 'c', 'd', 'e']);
      expect(
        [for (final one in phone.shown.skip(2)) one.preview],
        [
          [7],
          [1],
          [1],
        ],
      );
      expect(phone.steps.skip(2), everyElement(PhotoUploadStep.waiting));

      hold.complete();
      await phone.settle();
      expect(phone.landed, hasLength(5));
      expect(phone.shrinker.shrunk, 5);
    });

    test('has its picture while the phone is offline too, and goes when it '
        'is back', () async {
      final phone = _Phone(online: false, ids: ['k1', 'a', 'k2', 'b']);
      await phone.settle();
      phone.queue.add(event, [photo, photo]);
      await phone.settle();
      expect(phone.steps, everyElement(PhotoUploadStep.waiting));
      expect(
        [for (final one in phone.shown) one.preview],
        [
          [1],
          [1],
        ],
      );
      expect(phone.store.steps, isEmpty);

      phone.online.online = true;
      await phone.settle();
      expect(phone.landed, unorderedEquals(['a', 'b']));
      expect(phone.shrinker.shrunk, 2);
    });

    test('one the phone can\'t open says so when its turn comes, not '
        'before', () async {
      final phone = _Phone(online: false, ids: ['k1', 'a']);
      await phone.settle();
      var read = 0;
      phone.queue.add(event, [
        () async {
          read++;
          return Uint8List(0);
        },
      ]);
      await phone.settle();
      expect(phone.steps, [PhotoUploadStep.waiting]);
      expect(phone.shown.single.failure, isNull);
      expect(read, 1, reason: 'tried once ahead, and not again and again');

      phone.online.online = true;
      await phone.settle();
      expect(phone.shown.single.failure, EventPhotoFailureKind.unreadable);
      expect(phone.store.steps, isEmpty);
    });
  });

  test('one that fails stays with why while the others carry on, and goes '
      'again under the same id without being shrunk twice', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    phone.store.fails['upload a photo'] = [EventPhotoFailureKind.refused];
    phone.queue.add(event, [photo, photo]);
    await phone.settle();
    expect(phone.landed, ['b']);
    expect(phone.shown.single.key, 'k1');
    expect(phone.shown.single.step, PhotoUploadStep.failed);
    expect(phone.shown.single.failure, EventPhotoFailureKind.refused);

    phone.store.steps.clear();
    phone.queue.retry('k1');
    await phone.settle();
    expect(phone.store.steps, allSteps('a'));
    expect(phone.landed, ['b', 'a']);
    expect(phone.shrinker.shrunk, 2);
  });

  for (final (kind, step) in [
    (EventPhotoFailureKind.needsPlus, 'start a'),
    (EventPhotoFailureKind.full, 'start a'),
    (EventPhotoFailureKind.cancelled, 'start a'),
    (EventPhotoFailureKind.notFound, 'start a'),
    (EventPhotoFailureKind.tooMany, 'start a'),
  ]) {
    test('the server\'s no is kept as why: ${kind.name}', () async {
      final phone = _Phone(ids: ['k1', 'a']);
      await phone.settle();
      phone.store.fails[step] = [kind];
      phone.queue.add(event, [photo]);
      await phone.settle();
      expect(phone.store.steps, ['start a']);
      expect(phone.shown.single.failure, kind);
    });
  }

  test('a photo the phone can\'t open fails as unreadable, before the server '
      'hears of it', () async {
    final phone = _Phone();
    await phone.settle();
    phone.queue.add(event, [
      () async => Uint8List(0),
      () async => throw Exception('the file is gone'),
    ]);
    await phone.settle();
    expect(phone.store.steps, isEmpty);
    expect(
      [for (final one in phone.shown) one.failure],
      [EventPhotoFailureKind.unreadable, EventPhotoFailureKind.unreadable],
    );
  });

  group('a place that is gone', () {
    for (final (kind, step) in [
      (EventPhotoFailureKind.placeLost, 'start a'),
      (EventPhotoFailureKind.placeLost, 'upload a small'),
      (EventPhotoFailureKind.notFound, 'finish a'),
    ]) {
      test('starts once more under a fresh id: $step', () async {
        final phone = _Phone(ids: ['k1', 'a', 'b']);
        await phone.settle();
        phone.store.fails[step] = [kind];
        phone.queue.add(event, [photo]);
        await phone.settle();
        expect(phone.store.steps, containsAllInOrder(allSteps('b')));
        expect(phone.landed, ['b']);
      });
    }

    test('but only once a try, and then says what the server said', () async {
      final phone = _Phone(ids: ['k1', 'a', 'b']);
      await phone.settle();
      phone.store.fails['upload a small'] = [EventPhotoFailureKind.placeLost];
      phone.store.fails['start b'] = [EventPhotoFailureKind.needsPlus];
      phone.queue.add(event, [photo]);
      await phone.settle();
      expect(phone.shown.single.failure, EventPhotoFailureKind.needsPlus);

      phone.store.fails['upload b small'] = [EventPhotoFailureKind.placeLost];
      phone.store.fails.remove('start b');
      phone.queue.retry('k1');
      await phone.settle();
      expect(phone.landed, hasLength(1));
    });
  });

  group('a cover', () {
    test('goes up as one, and the photos beside it don\'t', () async {
      final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
      await phone.settle();
      expect(phone.queue.addCover(event, photo), 'k1');
      phone.queue.add(event, [photo]);
      expect([for (final one in phone.shown) one.forCover], [true, false]);
      await phone.settle();
      expect(phone.store.steps, containsAll(['start a as cover', 'start b']));
      expect(phone.landed, unorderedEquals(['a', 'b']));
    });

    test('picked again before it landed: only the last one goes on', () async {
      final phone = _Phone(ids: ['k1', 'a', 'k2', 'b', 'k3', 'c']);
      await phone.settle();
      final hold = phone.store.holds['upload a small'] = Completer<void>();
      phone.store.holds['upload b small'] = hold;
      phone.queue.addCover(event, photo);
      phone.queue.addCover('bowling', photo);
      await phone.settle();
      phone.queue.addCover(event, photo);
      hold.complete();
      await phone.settle();
      expect(phone.store.steps, contains('remove a'));
      expect(phone.landed, unorderedEquals(['b', 'c']));
    });
  });

  group('offline', () {
    test('photos wait, and go when the phone is back', () async {
      final phone = _Phone(online: false, ids: ['k1', 'a']);
      await phone.settle();
      phone.queue.add(event, [photo]);
      await phone.settle();
      expect(phone.steps, [PhotoUploadStep.waiting]);
      phone.online.online = true;
      await phone.settle();
      expect(phone.landed, ['a']);
    });

    test(
      'one cut off as the phone goes offline waits and doesn\'t fail',
      () async {
        final phone = _Phone(ids: ['k1', 'a']);
        await phone.settle();
        final hold = phone.store.holds['upload a photo'] = Completer<void>();
        phone.store.fails['upload a photo'] = [EventPhotoFailureKind.offline];
        phone.queue.add(event, [photo]);
        await phone.settle();
        phone.online.online = false;
        await phone.settle();
        hold.complete();
        await phone.settle();
        expect(phone.steps, [PhotoUploadStep.waiting]);
        phone.online.online = true;
        await phone.settle();
        expect(phone.landed, ['a']);
      },
    );

    test('no answer while the phone says it is online is a failure to try '
        'again', () async {
      final phone = _Phone(ids: ['k1', 'a']);
      await phone.settle();
      phone.store.fails['start a'] = [EventPhotoFailureKind.offline];
      phone.queue.add(event, [photo]);
      await phone.settle();
      expect(phone.shown.single.failure, EventPhotoFailureKind.offline);
    });
  });

  group('giving up', () {
    test('a photo with a place gives it back and goes no further', () async {
      final phone = _Phone(ids: ['k1', 'a']);
      await phone.settle();
      final hold = phone.store.holds['upload a small'] = Completer<void>();
      phone.queue.add(event, [photo]);
      await phone.settle();
      phone.queue.giveUp('k1');
      expect(phone.shown, isEmpty);
      hold.complete();
      await phone.settle();
      expect(phone.store.steps, ['start a', 'upload a small', 'remove a']);
      expect(phone.landed, isEmpty);
    });

    test('also when its place was still being kept', () async {
      final phone = _Phone(ids: ['k1', 'a']);
      await phone.settle();
      final hold = phone.store.holds['start a'] = Completer<void>();
      phone.queue.add(event, [photo]);
      await phone.settle();
      phone.queue.giveUp('k1');
      hold.complete();
      await phone.settle();
      expect(phone.store.steps, ['start a', 'remove a']);
    });

    test('a waiting one just goes, and the next takes its turn', () async {
      final phone = _Phone(online: false, ids: ['k1', 'a', 'k2', 'b']);
      await phone.settle();
      phone.queue.add(event, [photo, photo]);
      phone.queue.giveUp('k1');
      phone.online.online = true;
      await phone.settle();
      expect(phone.store.steps, allSteps('b'));
    });
  });

  group('someone else on the same phone', () {
    test(
      'sees and sends none of the photos the person before them left',
      () async {
        final phone = _Phone(ids: ['k1', 'a', 'k2', 'b', 'k3', 'c']);
        await phone.settle();
        final hold = phone.store.holds['start a'] = Completer<void>();
        phone.store.fails['start b'] = [EventPhotoFailureKind.refused];
        phone.queue.add(event, [photo, photo, photo]);
        await phone.settle();

        phone.auth.emit(null);
        await phone.settle();
        expect(phone.shown, isEmpty);
        phone.auth.emit(jordan);
        hold.complete();
        await phone.settle();
        expect(phone.shown, isEmpty);
        // The third went while the first was held, in the first person's time.
        expect(phone.landed, ['c']);
        expect(
          phone.store.steps.where((step) => step.startsWith('upload a')),
          isEmpty,
        );
      },
    );

    test('and nobody signed in adds nothing', () async {
      final phone = _Phone(auth: FakeAuth.signedOut());
      await phone.settle();
      expect(phone.queue.add(event, [photo]), isEmpty);
      expect(phone.shown, isEmpty);
    });
  });
}
