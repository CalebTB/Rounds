// What the photo screens read, and when it is read again (photos-1 Part A;
// Done when 1: another member sees a new photo within a few seconds).
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/ids/id_maker_provider.dart';
import 'package:rounds/core/photos/person_photo_providers.dart';
import 'package:rounds/features/photos/data/event_photo_providers.dart';
import 'package:rounds/features/photos/data/photo_reads.dart';
import 'package:rounds/features/photos/data/photo_uploads.dart';

import '../../../support/fake_auth.dart';
import '../../../support/fake_event_photo_store.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_id_maker.dart';
import '../../../support/fake_online_status.dart';
import '../../../support/fake_profile_photos.dart';
import '../../home/home_support.dart' show jordan, sam;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeEventPhotos photos;
  late FakeAuth auth;
  late ProviderContainer container;

  setUp(() async {
    photos = FakeEventPhotos(
      byEvent: {
        'bonfire': [photoOf('a')],
      },
    );
    auth = FakeAuth.signedInAs(sam);
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        onlineStatusProvider.overrideWithValue(FakeOnlineStatus()),
        idMakerProvider.overrideWithValue(FakeIdMaker()),
        eventPhotosRepositoryProvider.overrideWithValue(photos),
        eventPhotoStoreProvider.overrideWithValue(FakeEventPhotoStore()),
        photoShrinkerProvider.overrideWithValue(FakePhotoShrinker()),
        photoImageMakerProvider.overrideWithValue(TestPhoto.new),
      ],
    );
    addTearDown(container.dispose);
    container.listen(currentPersonProvider, (_, _) {});
    await pumpEventQueue();
  });

  List<String>? shown() => container
      .read(eventPhotosProvider('bonfire'))
      .value
      ?.map((photo) => photo.id)
      .toList();

  test('a friend\'s photo, a removed one and this phone\'s own each read the '
      'event again; another event\'s doesn\'t', () async {
    container
      ..listen(eventPhotosProvider('bonfire'), (_, _) {})
      ..listen(liveEventPhotosProvider('bonfire'), (_, _) {});
    await pumpEventQueue();
    expect(shown(), ['a']);

    photos.byEvent = {
      'bonfire': [photoOf('b'), photoOf('a')],
    };
    photos.heard('dinner');
    await pumpEventQueue();
    expect(shown(), ['a']);
    photos.heard('bonfire');
    await pumpEventQueue();
    expect(shown(), ['b', 'a']);

    photos.byEvent = {
      'bonfire': [photoOf('b')],
    };
    photos.heard(null);
    await pumpEventQueue();
    expect(shown(), ['b']);

    photos.byEvent = {
      'bonfire': [photoOf('mine'), photoOf('b')],
    };
    container.read(photoUploadsProvider.notifier).add('bonfire', [
      () async => Uint8List(3),
    ]);
    await pumpEventQueue();
    expect(shown(), ['mine', 'b']);
  });

  test('the album reads again on any change', () async {
    var reads = 0;
    container
      ..listen(photoAlbumProvider('usuals'), (_, now) {
        if (now is AsyncData && !now.isLoading) reads++;
      })
      ..listen(livePhotoAlbumProvider('usuals'), (_, _) {});
    await pumpEventQueue();
    photos.heard('bonfire');
    await pumpEventQueue();
    expect(reads, 2);
  });

  test('nothing one person read shows for the next', () async {
    container.listen(eventPhotosProvider('bonfire'), (_, _) {});
    await pumpEventQueue();
    photos.byEvent = {};
    auth.emit(jordan);
    await pumpEventQueue();
    expect(shown(), isEmpty);
  });

  test('a picture is linked once and kept for the person signed in; a file '
      'that is gone has none', () async {
    photos.gone.add('gone');
    Future<Object?> image(String path) =>
        container.read(eventPhotoImageProvider(path).future);
    final read = [image('a'), image('b'), image('gone')];
    expect(await read.wait, [
      TestPhoto(Uri.parse('https://photos.test/a')),
      TestPhoto(Uri.parse('https://photos.test/b')),
      null,
    ]);
    await image('a');
    expect(photos.linksAsked, [
      ['a', 'b', 'gone'],
    ]);

    auth.emit(jordan);
    await pumpEventQueue();
    await image('a');
    expect(photos.linksAsked, hasLength(2));
  });
}
