import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/id_maker_provider.dart';

import '../../support/fake_id_maker.dart';

final _v4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  test('the app makes ids with the phone\'s secure source', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(idMakerProvider), isA<SecureIdMaker>());
  });

  test('the phone\'s ids are version 4 UUIDs, a new one each time', () {
    const ids = SecureIdMaker();
    final made = [for (var i = 0; i < 50; i++) ids.newId()];
    for (final id in made) {
      expect(_v4.hasMatch(id), isTrue, reason: id);
    }
    expect(made.toSet(), hasLength(made.length));
  });

  test('the fake hands out its fixed ids in order, then seeded UUIDs, the '
      'same on every run', () {
    final ids = FakeIdMaker(['first', 'second'], 3);
    final made = [for (var i = 0; i < 4; i++) ids.newId()];
    expect(made.take(2), ['first', 'second']);
    expect(made.skip(2).every(_v4.hasMatch), isTrue);
    expect(made[2], isNot(made[3]));
    final again = FakeIdMaker(['first', 'second'], 3);
    expect([for (var i = 0; i < 4; i++) again.newId()], made);
    expect(ids.handedOut, made);
  });
}
