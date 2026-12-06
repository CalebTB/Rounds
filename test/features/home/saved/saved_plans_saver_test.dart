// Saving Home's plans (Sprint 15): stamped with the app's clock, never the
// same plans twice in a row, and a failed write tried again next time.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/saved/saved_plans_saver.dart';

import '../../../support/fake_clock.dart';
import '../../../support/fake_saved_plans_store.dart';
import '../../../support/saved_plans_kit.dart';

void main() {
  test('saves with now as savedAt, and skips the same plans again', () async {
    final store = FakeSavedPlansStore();
    final clock = FakeClock(DateTime.utc(2026, 11, 28, 22, 12));
    var told = 0;
    final saver = SavedPlansSaver(
      store: store,
      clock: clock,
      onSaved: () => told++,
    );

    await saver.save((now) => savedPlans(savedAt: now));
    expect(store.written.single.savedAt, clock.current);
    expect(told, 1);

    clock.current = clock.current.add(const Duration(minutes: 5));
    await saver.save((now) => savedPlans(savedAt: now));
    expect(store.written, hasLength(1));

    await saver.save((now) => savedPlans(money: savedMoney(), savedAt: now));
    expect(store.written, hasLength(2));
    expect(store.written.last.savedAt, clock.current);
    expect(told, 2);
  });

  test(
    'a failed write is let go, and the same plans are written next time',
    () async {
      final store = FakeSavedPlansStore()..failure = Exception('disk full');
      final saver = SavedPlansSaver(store: store, clock: FakeClock(testToday));
      await saver.save((now) => savedPlans(savedAt: now));
      expect(store.plans, isEmpty);

      store.failure = null;
      await saver.save((now) => savedPlans(savedAt: now));
      expect(store.written, hasLength(1));
    },
  );
}
