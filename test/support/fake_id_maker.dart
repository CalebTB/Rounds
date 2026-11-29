import 'dart:math';

import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/random_uuid.dart';

/// Hands out known ids: [fixed] first, in order, then version 4 UUIDs from
/// a random source seeded with [seed], the same ones on every run.
/// [handedOut] is every id it has made, in order.
class FakeIdMaker implements IdMaker {
  FakeIdMaker([List<String> fixed = const [], int seed = 1])
    : _fixed = List.of(fixed),
      _random = Random(seed);

  final List<String> _fixed;
  final Random _random;
  final handedOut = <String>[];

  @override
  String newId() {
    final id = _fixed.isEmpty ? randomUuid(_random) : _fixed.removeAt(0);
    handedOut.add(id);
    return id;
  }
}
