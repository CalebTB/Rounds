// Saving a photo to the phone through the gal package (photos-1, Part C),
// with the phone's side played here: what the package is asked, and how
// each of its answers reaches the screen.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/photo_save/gal_photo_saver.dart';
import 'package:rounds/core/photo_save/photo_save_providers.dart';
import 'package:rounds/core/photo_save/photo_saver.dart';

const _gal = MethodChannel('gal');
const _saver = GalPhotoSaver();
final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];
  var allowed = true;
  PlatformException? refuses;

  setUp(() {
    calls.clear();
    allowed = true;
    refuses = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_gal, (call) async {
          calls.add(call);
          if (call.method == 'requestPermission') return allowed;
          if (refuses case final refusal?) throw refusal;
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_gal, null);
  });

  Map<Object?, Object?> put() =>
      calls.singleWhere((call) => call.method == 'putImageBytes').arguments
          as Map<Object?, Object?>;

  test('asks to add, then adds the picture under its name, in no '
      'album', () async {
    final outcome = await _saver.save(
      _jpeg,
      name: 'Photo from Bonfire night.jpg',
    );
    expect(outcome, PhotoSaveOutcome.saved);
    expect(calls.first.method, 'requestPermission');
    expect(calls.first.arguments, {'toAlbum': false});
    expect(put()['bytes'], _jpeg);
    expect(put()['name'], 'Photo from Bonfire night');
    expect(put()['album'], isNull);
  });

  test('a name with no ending goes as it is', () async {
    await _saver.save(_jpeg, name: 'Photo');
    expect(put()['name'], 'Photo');
  });

  test('when the person says no, nothing is added and it says not '
      'allowed', () async {
    allowed = false;
    expect(
      await _saver.save(_jpeg, name: 'Photo.jpg'),
      PhotoSaveOutcome.notAllowed,
    );
    expect(calls.where((call) => call.method == 'putImageBytes'), isEmpty);
  });

  test('when the phone refuses as it adds, it says not allowed', () async {
    refuses = PlatformException(code: 'PERMISSION_DENIED');
    expect(
      await _saver.save(_jpeg, name: 'Photo.jpg'),
      PhotoSaveOutcome.notAllowed,
    );
  });

  test('no room on the phone is a failure, never a save', () async {
    refuses = PlatformException(code: 'NOT_ENOUGH_SPACE');
    await expectLater(
      _saver.save(_jpeg, name: 'Photo.jpg'),
      throwsA(isA<PhotoSaveFailure>()),
    );
  });

  test('a phone with nothing to save with is a failure', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_gal, null);
    await expectLater(
      _saver.save(_jpeg, name: 'Photo.jpg'),
      throwsA(isA<PhotoSaveFailure>()),
    );
  });

  test('is what Save uses', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(photoSaverProvider), isA<GalPhotoSaver>());
  });
}
