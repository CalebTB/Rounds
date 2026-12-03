// The profile photo paths (Sprint 11): read for whoever is signed in, and
// no photos at all, never an error, when they can't be read.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/photos/profile_photo_paths.dart';
import 'package:rounds/core/setup/setup_gate.dart';

class _Paths implements ProfilePhotoPaths {
  Map<String, String> paths = {};
  bool fails = false;
  var reads = 0;

  @override
  Future<Map<String, String>> read() async {
    reads++;
    if (fails) throw Exception('offline');
    return paths;
  }
}

void main() {
  late _Paths paths;
  late StreamController<SignedInPerson?> person;
  late ProviderContainer container;

  setUp(() {
    paths = _Paths();
    person = StreamController<SignedInPerson?>();
    container = ProviderContainer(
      overrides: [
        profilePhotoPathsReaderProvider.overrideWithValue(paths),
        signedInPersonProvider.overrideWith((ref) => person.stream),
        currentGroupIdProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(() => unawaited(person.close()));
  });

  test('the paths read, by person id', () async {
    paths.paths = {'sam': 'sam/one.jpg'};
    expect(await container.read(profilePhotoPathsProvider.future), {
      'sam': 'sam/one.jpg',
    });
  });

  test('a failed read is no photos, not an error', () async {
    paths.fails = true;
    expect(await container.read(profilePhotoPathsProvider.future), isEmpty);
  });

  test('read again when someone else signs in', () async {
    final sub = container.listen(profilePhotoPathsProvider, (_, _) {});
    addTearDown(sub.close);
    person.add(const SignedInPerson(id: 'sam'));
    await Future<void>.delayed(Duration.zero);
    await container.read(profilePhotoPathsProvider.future);
    final before = paths.reads;
    // The same person again is no new read.
    person.add(const SignedInPerson(id: 'sam'));
    await Future<void>.delayed(Duration.zero);
    await container.read(profilePhotoPathsProvider.future);
    expect(paths.reads, before);
    person.add(const SignedInPerson(id: 'jordan'));
    await Future<void>.delayed(Duration.zero);
    await container.read(profilePhotoPathsProvider.future);
    expect(paths.reads, before + 1);
  });
}
