import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/ids/random_uuid.dart';

final _v4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  test('it is a version 4 UUID, as the server\'s uuid columns take', () {
    final random = Random(7);
    for (var i = 0; i < 200; i++) {
      final id = randomUuid(random);
      expect(_v4.hasMatch(id), isTrue, reason: id);
    }
  });

  test('the same seed gives the same id; the phone\'s own source differs '
      'each time', () {
    expect(randomUuid(Random(1)), randomUuid(Random(1)));
    expect(randomUuid(), isNot(randomUuid()));
  });
}
