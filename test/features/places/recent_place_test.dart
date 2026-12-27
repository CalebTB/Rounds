// A recent place on its own: what its row says, what tells two places
// apart, which words find it while typing, and how it is kept on the
// phone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/places/recent_place.dart';

import 'places_support.dart';

void main() {
  group('the row', () {
    test('says the name, with the address under it', () {
      final alibi = place('The Alibi', address: '40 Dock Road, Springfield');
      expect(alibi.title, 'The Alibi');
      expect(alibi.detail, '40 Dock Road, Springfield');
    });

    test('of a place with a name alone has one line', () {
      final park = place('Riverside Park');
      expect(park.title, 'Riverside Park');
      expect(park.detail, isNull);
    });

    test('of a place with an address alone says the address once', () {
      final corner = place(null, address: '9 Elm Street');
      expect(corner.title, '9 Elm Street');
      expect(corner.detail, isNull);
    });
  });

  group('two places are the same', () {
    test('when the name and the address read the same, whatever their '
        'capitals', () {
      expect(
        place('the alibi', address: '40 DOCK ROAD').key,
        place('The Alibi', address: '40 Dock Road').key,
      );
    });

    test('only when both do', () {
      final alibi = place('The Alibi', address: '40 Dock Road');
      expect(place('The Alibi').key, isNot(alibi.key));
      expect(place('The Alibi', address: '41 Dock Road').key, isNot(alibi.key));
      // A name is never taken for an address.
      expect(place(null, address: 'The Alibi').key, isNot(alibi.key));
      expect(
        place(null, address: 'The Alibi').key,
        isNot(place('The Alibi').key),
      );
    });

    test('and one of each is kept, the newest use first', () {
      final newest = place(
        'The Alibi',
        address: '40 Dock Road',
        usedAt: DateTime.utc(2026, 12, 3),
      );
      final wall = place('The Wall', usedAt: DateTime.utc(2026, 12, 2));
      final older = place(
        'the alibi',
        address: '40 dock road',
        usedAt: DateTime.utc(2026, 12, 1),
      );
      expect(onePerPlace([newest, wall, older]), [newest, wall]);
      expect(onePerPlace(const []), isEmpty);
    });
  });

  group('typing', () {
    final jordans = place(
      'Jordan’s place',
      address: '214 Maple Street, Springfield',
    );

    test('finds a place by the start of any word of its name', () {
      expect(jordans.matches('jor'), isTrue);
      expect(jordans.matches('PLA'), isTrue);
      expect(jordans.matches('Jordan’s pl'), isTrue);
    });

    test('finds it by a word of its address', () {
      expect(jordans.matches('maple'), isTrue);
      expect(jordans.matches('214'), isTrue);
      expect(jordans.matches('spring'), isTrue);
    });

    test('does not find it by the middle of a word', () {
      expect(jordans.matches('ordan'), isFalse);
      expect(jordans.matches('aple'), isFalse);
      expect(jordans.matches('the'), isFalse);
    });

    test('ignores spaces round what is typed, and nothing typed finds '
        'every place', () {
      expect(jordans.matches('  maple '), isTrue);
      expect(jordans.matches(''), isTrue);
      expect(jordans.matches('   '), isTrue);
    });

    test('finds a place with an address alone', () {
      final corner = place(null, address: '9 Elm Street');
      expect(corner.matches('elm'), isTrue);
      expect(corner.matches('oak'), isFalse);
    });
  });

  group('the phone’s copy', () {
    test('reads back as it was written', () {
      for (final kept in [
        place('The Alibi', address: '40 Dock Road'),
        place('Riverside Park'),
        place(null, address: '9 Elm Street'),
      ]) {
        expect(RecentPlace.fromJson(kept.toJson()), kept);
      }
    });

    test('leaves out what a place lacks', () {
      expect(place('Riverside Park').toJson().keys, ['name', 'used_at']);
    });

    test('of a row that can’t be read is no place', () {
      expect(RecentPlace.fromJson(null), isNull);
      expect(RecentPlace.fromJson('The Alibi'), isNull);
      expect(RecentPlace.fromJson({'name': 'The Alibi'}), isNull);
      expect(
        RecentPlace.fromJson({'name': 'The Alibi', 'used_at': 'soon'}),
        isNull,
      );
      expect(
        RecentPlace.fromJson({'name': 7, 'used_at': '2026-12-01T00:00:00Z'}),
        isNull,
      );
      expect(RecentPlace.fromJson({'used_at': '2026-12-01T00:00:00Z'}), isNull);
    });
  });
}
