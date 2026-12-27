// What this phone is adding to one event (photos-1 Part B): the lot
// counted for "Adding 8 photos, 5 done" and the switch's ring, the photos
// that landed, trying again, and letting go when the person signs out.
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
import 'package:rounds/features/photos/event/event_photo_adding.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_event_photo_store.dart';
import '../../../support/fake_id_maker.dart';
import '../../../support/fake_online_status.dart';
import '../../home/home_support.dart' show jordan, sam;

const _event = 'bonfire';

Future<Uint8List> _photo() async => Uint8List.fromList([1, 2, 3]);

class _Phone {
  _Phone({List<String> ids = const [], bool listen = true}) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        onlineStatusProvider.overrideWithValue(FakeOnlineStatus()),
        idMakerProvider.overrideWithValue(FakeIdMaker(ids)),
        eventPhotoStoreProvider.overrideWithValue(store),
        photoShrinkerProvider.overrideWithValue(FakePhotoShrinker()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(photoUploadsProvider, (_, _) {});
    if (listen) page = container.listen(provider, (_, _) {});
  }

  final auth = FakeAuth.signedInAs(sam);
  final store = FakeEventPhotoStore();
  late final ProviderContainer container;
  ProviderSubscription<EventPhotoAdding>? page;

  final provider = eventPhotoAddingProvider(_event);

  PhotoUploads get queue => container.read(photoUploadsProvider.notifier);
  EventPhotoAdding get adding => container.read(provider);
  EventPhotoAddingController get controller =>
      container.read(provider.notifier);

  Future<void> settle() => pumpEventQueue();
}

void main() {
  test('nothing is being added until photos are', () async {
    final phone = _Phone();
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
    expect(phone.adding.total, 0);
    expect(phone.adding.share, isNull);
  });

  test('photos added are one lot: how many, how many are up, and each '
      'that lands with its small copy', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b', 'k3', 'c']);
    await phone.settle();
    final holdA = phone.store.holds['finish a'] = Completer<void>();
    final holdB = phone.store.holds['finish b'] = Completer<void>();
    final holdC = phone.store.holds['finish c'] = Completer<void>();
    phone.queue.add(_event, [_photo, _photo, _photo]);
    await phone.settle();
    expect(phone.adding.uploads, hasLength(3));
    expect(phone.adding.total, 3);
    expect(phone.adding.done, 0);
    expect(phone.adding.share, 0);

    holdA.complete();
    await phone.settle();
    expect(
      [for (final upload in phone.adding.uploads) upload.key],
      ['k2', 'k3'],
    );
    expect(phone.adding.total, 3, reason: 'still the same lot');
    expect(phone.adding.done, 1);
    expect(phone.adding.share, closeTo(1 / 3, 0.001));
    expect(phone.adding.landed.keys, ['a']);
    expect(phone.adding.landed['a']!.key, 'k1');
    expect(phone.adding.landed['a']!.preview, [1], reason: 'the small copy');

    holdB.complete();
    holdC.complete();
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
    expect(phone.adding.total, 0, reason: 'the lot is over');
    expect(phone.adding.done, 0);
    expect(phone.adding.share, isNull);
    expect(phone.adding.landed.keys, ['a', 'b', 'c']);
  });

  test('more added while some are on their way join the lot', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    final holdA = phone.store.holds['finish a'] = Completer<void>();
    final holdB = phone.store.holds['finish b'] = Completer<void>();
    phone.queue.add(_event, [_photo]);
    await phone.settle();
    phone.queue.add(_event, [_photo]);
    await phone.settle();
    expect(phone.adding.total, 2);
    holdA.complete();
    await phone.settle();
    expect((phone.adding.total, phone.adding.done), (2, 1));
    holdB.complete();
    await phone.settle();
  });

  test('another event’s photos aren’t this one’s', () async {
    final phone = _Phone(ids: ['k1', 'a']);
    await phone.settle();
    phone.store.holds['finish a'] = Completer<void>();
    phone.queue.add('dinner', [_photo]);
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
    expect(phone.adding.total, 0);
    phone.store.holds['finish a']!.complete();
    await phone.settle();
    expect(phone.adding.landed, isEmpty);
  });

  test('a failed photo isn’t on its way; trying again sends the ones '
      'that can still go, and leaves one refused for good', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    phone.store.fails['start a'] = [EventPhotoFailureKind.refused];
    phone.store.fails['start b'] = [EventPhotoFailureKind.full];
    phone.queue.add(_event, [_photo, _photo]);
    await phone.settle();
    expect(phone.adding.going, isEmpty);
    expect(phone.adding.failed, hasLength(2));
    expect(phone.adding.total, 0);
    expect(phone.adding.share, isNull);

    phone.controller.tryAgain();
    await phone.settle();
    expect([for (final upload in phone.adding.uploads) upload.key], ['k2']);
    expect(phone.adding.uploads.single.step, PhotoUploadStep.failed);
    expect(phone.adding.landed.keys, ['a']);

    phone.controller.removeRefused();
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
  });

  test('one failed photo is tried again, or taken away when it can’t '
      'go', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    phone.store.fails['start a'] = [EventPhotoFailureKind.refused];
    phone.store.fails['start b'] = [EventPhotoFailureKind.cancelled];
    phone.queue.add(_event, [_photo, _photo]);
    await phone.settle();

    phone.controller.tryOrRemove('k2');
    await phone.settle();
    expect([for (final upload in phone.adding.uploads) upload.key], ['k1']);
    expect(phone.adding.landed, isEmpty);

    phone.controller.tryOrRemove('k1');
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
    expect(phone.adding.landed.keys, ['a']);
  });

  test('which failures are worth trying again', () {
    for (final kind in EventPhotoFailureKind.values) {
      expect(
        canTryAgain(kind),
        const {
          EventPhotoFailureKind.offline,
          EventPhotoFailureKind.tooMany,
          EventPhotoFailureKind.placeLost,
          EventPhotoFailureKind.refused,
        }.contains(kind),
        reason: '$kind',
      );
    }
    expect(canTryAgain(null), isTrue);
  });

  test('the count is still right when the person leaves the event while '
      'photos go up and comes back', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    final holdA = phone.store.holds['finish a'] = Completer<void>();
    final holdB = phone.store.holds['finish b'] = Completer<void>();
    phone.queue.add(_event, [_photo, _photo]);
    await phone.settle();
    // The page goes away.
    phone.page!.close();
    await phone.settle();
    holdA.complete();
    await phone.settle();
    // And comes back.
    expect((phone.adding.total, phone.adding.done), (2, 1));
    expect(phone.adding.landed.keys, ['a']);
    holdB.complete();
    await phone.settle();
  });

  test('with nothing in the queue it lets go once nobody is looking, so '
      'nothing is kept', () async {
    final phone = _Phone(ids: ['k1', 'a']);
    await phone.settle();
    phone.queue.add(_event, [_photo]);
    await phone.settle();
    expect(phone.adding.landed.keys, ['a']);
    phone.page!.close();
    await phone.settle();
    // Read afresh, it has forgotten the photo: it was let go.
    expect(phone.adding.landed, isEmpty);
  });

  test('signing out, or another person signing in, starts it again: the '
      'next person sees none of the last one’s photos', () async {
    final phone = _Phone(ids: ['k1', 'a', 'k2', 'b']);
    await phone.settle();
    phone.store.holds['finish b'] = Completer<void>();
    phone.queue.add(_event, [_photo, _photo]);
    await phone.settle();
    expect(phone.adding.landed.keys, ['a']);
    expect(phone.adding.uploads, hasLength(1));

    phone.auth.emit(jordan);
    await phone.settle();
    expect(phone.adding.uploads, isEmpty);
    expect(phone.adding.landed, isEmpty);
    expect(phone.adding.total, 0);
  });
}
