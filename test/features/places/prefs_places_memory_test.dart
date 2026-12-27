// What the phone keeps about a group's recent places, through
// shared_preferences: the places last read and the ones taken off the
// list, for each person and group apart.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/places/prefs_places_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'places_support.dart';

const sam = 'sam';
const alex = 'alex';
const usuals = 'usuals';
const bookClub = 'book-club';

void main() {
  const memory = PrefsPlacesMemory();
  final alibi = place('The Alibi', address: '40 Dock Road');
  final park = place('Riverside Park');
  final noon = DateTime.utc(2026, 12, 12, 12);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the places last read', () {
    test('are none before anything is kept', () async {
      expect(await memory.places(sam, usuals), isNull);
    });

    test('come back in the order they were kept', () async {
      await memory.remember(sam, usuals, [alibi, park]);
      expect(await memory.places(sam, usuals), [alibi, park]);
    });

    test('can be kept as none, which is not the same as never read', () async {
      await memory.remember(sam, usuals, const []);
      expect(await memory.places(sam, usuals), isEmpty);
    });

    test('are replaced by the next ones', () async {
      await memory.remember(sam, usuals, [alibi, park]);
      await memory.remember(sam, usuals, [park]);
      expect(await memory.places(sam, usuals), [park]);
    });

    test('are kept for each person and each group apart', () async {
      await memory.remember(sam, usuals, [alibi]);
      await memory.remember(sam, bookClub, [park]);
      expect(await memory.places(sam, usuals), [alibi]);
      expect(await memory.places(sam, bookClub), [park]);
      expect(await memory.places(alex, usuals), isNull);
    });

    test('that can’t be read count as never read', () async {
      SharedPreferences.setMockInitialValues({
        PrefsPlacesMemory.placesKey(sam, usuals): 'not json',
        PrefsPlacesMemory.placesKey(sam, bookClub): '{"name":"The Alibi"}',
      });
      expect(await memory.places(sam, usuals), isNull);
      expect(await memory.places(sam, bookClub), isNull);
    });

    test('skip a row that can’t be read and keep the rest', () async {
      SharedPreferences.setMockInitialValues({
        PrefsPlacesMemory.placesKey(sam, usuals):
            '[{"name":"The Alibi"},'
            '{"name":"Riverside Park","used_at":"2026-11-01T00:00:00.000Z"}]',
      });
      expect(await memory.places(sam, usuals), [park]);
    });
  });

  group('the places taken off the list', () {
    test('are none to begin with', () async {
      expect(await memory.removed(sam, usuals), isEmpty);
    });

    test('are kept with when, one after another', () async {
      await memory.remove(sam, usuals, alibi.key, noon);
      await memory.remove(
        sam,
        usuals,
        park.key,
        noon.add(const Duration(minutes: 1)),
      );
      expect(await memory.removed(sam, usuals), {
        alibi.key: noon,
        park.key: noon.add(const Duration(minutes: 1)),
      });
    });

    test('come back when put back, and the others stay off', () async {
      await memory.remove(sam, usuals, alibi.key, noon);
      await memory.remove(sam, usuals, park.key, noon);
      await memory.restore(sam, usuals, alibi.key);
      expect(await memory.removed(sam, usuals), {park.key: noon});
      // Putting back one that isn't off changes nothing.
      await memory.restore(sam, usuals, alibi.key);
      expect(await memory.removed(sam, usuals), {park.key: noon});
    });

    test('are kept for each person and each group apart', () async {
      await memory.remove(sam, usuals, alibi.key, noon);
      expect(await memory.removed(sam, bookClub), isEmpty);
      expect(await memory.removed(alex, usuals), isEmpty);
    });

    test('are not touched by the places being read again', () async {
      await memory.remove(sam, usuals, alibi.key, noon);
      await memory.remember(sam, usuals, [alibi, park]);
      expect(await memory.removed(sam, usuals), {alibi.key: noon});
    });

    test('that can’t be read count as none', () async {
      SharedPreferences.setMockInitialValues({
        PrefsPlacesMemory.removedKey(sam, usuals): '[1, 2',
        PrefsPlacesMemory.removedKey(sam, bookClub):
            '{"a":"2026-12-12T12:00:00.000Z","b":"never"}',
      });
      expect(await memory.removed(sam, usuals), isEmpty);
      expect(await memory.removed(sam, bookClub), {'a': noon});
    });
  });
}
