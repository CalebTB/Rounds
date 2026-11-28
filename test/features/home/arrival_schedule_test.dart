// When Home's content plays its part of Motion 23, counted from when it
// shows, for a first read that lands in time, late, or very late.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/home/arrival_schedule.dart';

const fast = AppDurations.durationFast;
const stagger = AppDurations.durationStagger;
const base = AppDurations.durationBase;

void main() {
  test('in time, the card keeps its turn and the toast waits for the tab '
      'bar', () {
    final now = ArrivalSchedule.after(Duration.zero);
    expect(now.blocksWait, fast + stagger * 2);
    expect(now.toastWait, fast + stagger * 3 + base);
    expect(ArrivalSchedule.window, fast + stagger * 3 + base);
  });

  test('a little late, the card still starts on its turn', () {
    final late = ArrivalSchedule.after(stagger);
    expect(late.blocksWait, fast + stagger);
    expect(late.toastWait, fast + stagger * 2 + base);
  });

  test('after its turn, the card rises at once and the toast waits for the '
      'steps if the tab bar is already up', () {
    final steps = stagger + fast;
    final behind = ArrivalSchedule.after(fast + stagger * 3);
    expect(behind.blocksWait, Duration.zero);
    expect(behind.toastWait, base);

    final skeleton = ArrivalSchedule.after(LoadingTiming.quietFor + base);
    expect(skeleton.blocksWait, Duration.zero);
    expect(skeleton.toastWait, steps);

    final ages = ArrivalSchedule.after(const Duration(seconds: 5));
    expect(ages, ArrivalSchedule.after(ArrivalSchedule.window));
    expect(ages.blocksWait, Duration.zero);
    expect(ages.toastWait, steps);
  });
}
