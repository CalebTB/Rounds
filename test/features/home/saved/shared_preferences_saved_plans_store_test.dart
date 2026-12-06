// Home's saved plans in the phone's preferences (Sprint 15): one copy per
// person, read, written and cleared for that person only.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/saved/shared_preferences_saved_plans_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/saved_plans_kit.dart';

void main() {
  const store = SharedPreferencesSavedPlansStore();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nothing saved reads as none', () async {
    expect(await store.read('p1'), isNull);
  });

  test('a write reads back for its person, and only theirs', () async {
    final sams = savedPlans(personId: 'p1', money: savedMoney());
    final jordans = savedPlans(personId: 'p2', groupId: 'g2');
    await store.write(sams);
    await store.write(jordans);
    expect(await store.read('p1'), sams);
    expect(await store.read('p2'), jordans);
    expect(await store.read('p3'), isNull);
  });

  test('a later write takes the place of the one before', () async {
    await store.write(savedPlans(savedAt: DateTime.utc(2026, 11, 27)));
    final later = savedPlans(hasAnyEvent: false, upcoming: const []);
    await store.write(later);
    expect(await store.read('p1'), later);
  });

  test('clear forgets that person and keeps everyone else', () async {
    await store.write(savedPlans(personId: 'p1'));
    final jordans = savedPlans(personId: 'p2');
    await store.write(jordans);
    await store.clear('p1');
    expect(await store.read('p1'), isNull);
    expect(await store.read('p2'), jordans);
  });

  test('a broken or mislabelled value reads as none', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesSavedPlansStore.keyFor('p1'): '{"version": 1',
    });
    expect(await store.read('p1'), isNull);

    await store.write(savedPlans(personId: 'p2'));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      SharedPreferencesSavedPlansStore.keyFor('p3'),
      prefs.getString(SharedPreferencesSavedPlansStore.keyFor('p2'))!,
    );
    expect(await store.read('p3'), isNull);
  });
}
