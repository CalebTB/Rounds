// Home's saved plans in the phone's preferences (Sprint 15): one copy per
// person per group (Sprint 16), read, written and cleared for that person
// and group only.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/saved/saved_plans_json.dart';
import 'package:rounds/features/home/saved/shared_preferences_saved_plans_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/saved_plans_kit.dart';

void main() {
  const store = SharedPreferencesSavedPlansStore();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nothing saved reads as none', () async {
    expect(await store.read('p1', 'g1'), isNull);
  });

  test('a write reads back for its person, and only theirs', () async {
    final sams = savedPlans(personId: 'p1', money: savedMoney());
    final jordans = savedPlans(personId: 'p2', groupId: 'g2');
    await store.write(sams);
    await store.write(jordans);
    expect(await store.read('p1', 'g1'), sams);
    expect(await store.read('p2', 'g2'), jordans);
    expect(await store.read('p3', 'g1'), isNull);
  });

  test('each group keeps its own, and one group never reads as another '
      '(Sprint 16)', () async {
    final usuals = savedPlans(groupId: 'g1');
    final climbers = savedPlans(groupId: 'g2', hasAnyEvent: false);
    await store.write(usuals);
    await store.write(climbers);
    expect(await store.read('p1', 'g1'), usuals);
    expect(await store.read('p1', 'g2'), climbers);
    expect(await store.read('p1', 'g3'), isNull);
    expect(
      SharedPreferencesSavedPlansStore.keyFor('p1', 'g2'),
      'home_plans:p1:g2',
    );
  });

  test('a later write takes the place of the one before', () async {
    await store.write(savedPlans(savedAt: DateTime.utc(2026, 11, 27)));
    final later = savedPlans(hasAnyEvent: false, upcoming: const []);
    await store.write(later);
    expect(await store.read('p1', 'g1'), later);
  });

  test('clear forgets that person and keeps everyone else', () async {
    await store.write(savedPlans(personId: 'p1'));
    await store.write(savedPlans(personId: 'p1', groupId: 'g2'));
    final jordans = savedPlans(personId: 'p2');
    await store.write(jordans);
    await store.clear('p1');
    expect(await store.read('p1', 'g1'), isNull);
    expect(await store.read('p1', 'g2'), isNull);
    expect(await store.read('p2', 'g1'), jordans);
  });

  test('clearing one group keeps their other groups (Sprint 16)', () async {
    await store.write(savedPlans(groupId: 'g1'));
    final climbers = savedPlans(groupId: 'g2');
    await store.write(climbers);
    await store.clear('p1', groupId: 'g1');
    expect(await store.read('p1', 'g1'), isNull);
    expect(await store.read('p1', 'g2'), climbers);
  });

  test('Sprint 15\'s one copy reads as its own group only, and clears with '
      'it', () async {
    final old = savedPlans(groupId: 'g1');
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSavedPlansStore.oldKeyFor('p1'): SavedPlansJson.encode(
        old,
      ),
    });
    expect(await store.read('p1', 'g1'), old);
    expect(await store.read('p1', 'g2'), isNull);
    await store.clear('p1', groupId: 'g2');
    expect(await store.read('p1', 'g1'), old);
    await store.clear('p1', groupId: 'g1');
    expect(await store.read('p1', 'g1'), isNull);
  });

  test('a broken or mislabelled value reads as none', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSavedPlansStore.keyFor('p1', 'g1'): '{"version": 1',
    });
    expect(await store.read('p1', 'g1'), isNull);

    await store.write(savedPlans(personId: 'p2'));
    final prefs = await SharedPreferences.getInstance();
    final jordans = prefs.getString(
      SharedPreferencesSavedPlansStore.keyFor('p2', 'g1'),
    )!;
    await prefs.setString(
      SharedPreferencesSavedPlansStore.keyFor('p3', 'g1'),
      jordans,
    );
    await prefs.setString(
      SharedPreferencesSavedPlansStore.keyFor('p2', 'g2'),
      jordans,
    );
    expect(await store.read('p3', 'g1'), isNull);
    expect(await store.read('p2', 'g2'), isNull);
  });
}
