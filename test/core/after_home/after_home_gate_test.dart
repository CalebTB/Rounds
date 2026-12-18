import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/after_home/after_home_gate.dart';
import 'package:rounds/core/after_home/after_home_show.dart';

/// The after-Home gate (whats-new-1, Builds 3; Done when 14): one place,
/// one show per open, in order, only on a plain start; and its second
/// door, Home's first arrival after setup (tour-1, Builds 3).
void main() {
  late BuildContext context;

  Future<void> pumpHome(WidgetTester tester) => tester.pumpWidget(
    Builder(
      builder: (built) {
        context = built;
        return const SizedBox();
      },
    ),
  );

  testWidgets('Done when 14: a second, earlier show that is due takes the '
      'open instead, and the later one waits', (tester) async {
    await pumpHome(tester);
    final whatsNew = _Show(20);
    final tour = _Show(10);
    final gate = AfterHomeGate([whatsNew, tour]);

    expect(await gate.arrived(context), same(tour));
    expect(tour.shown, 1);
    expect(whatsNew.shown, 0);
    expect(whatsNew.asked, 0, reason: 'only asked once the earlier is not due');
  });

  testWidgets('an earlier show that is not due lets the next one show', (
    tester,
  ) async {
    await pumpHome(tester);
    final whatsNew = _Show(20);
    final tour = _Show(10, due: false);
    final gate = AfterHomeGate([whatsNew, tour]);

    expect(await gate.arrived(context), same(whatsNew));
    expect(whatsNew.shown, 1);
    expect(tour.shown, 0);
  });

  testWidgets('one show per open: a later arrival shows nothing', (
    tester,
  ) async {
    await pumpHome(tester);
    final show = _Show(20);
    final gate = AfterHomeGate([show]);

    await gate.arrived(context);
    expect(await gate.arrived(context), isNull);
    expect(show.shown, 1);
    expect(show.asked, 1);
  });

  testWidgets('nothing shows when the start is not plain', (tester) async {
    await pumpHome(tester);
    final show = _Show(20);
    final gate = AfterHomeGate([show], plain: (_) => false);

    expect(await gate.arrived(context), isNull);
    expect(show.asked, 0);
    expect(show.shown, 0);
  });

  testWidgets('a push or link that lands while the shows are asked stops '
      'it', (tester) async {
    await pumpHome(tester);
    var plain = true;
    final asking = Completer<bool>();
    final show = _Show(20, answer: asking);
    final gate = AfterHomeGate([show], plain: (_) => plain);

    final shown = gate.arrived(context);
    plain = false;
    asking.complete(true);
    expect(await shown, isNull);
    expect(show.shown, 0);
  });

  testWidgets('a show that cannot say is passed over', (tester) async {
    await pumpHome(tester);
    final broken = _Show(10, fails: true);
    final next = _Show(20);
    final gate = AfterHomeGate([next, broken]);

    expect(await gate.arrived(context), same(next));
  });

  testWidgets('a show is told the cold start opened the gate', (tester) async {
    await pumpHome(tester);
    final show = _Show(10);
    await AfterHomeGate([show]).arrived(context);
    expect(show.doors, [AfterHomeDoor.coldStart]);
  });

  group('the first arrival after setup (tour-1, Builds 3)', () {
    /// Home inside a navigator, as the app's tabs are, with what is over
    /// it to come.
    Future<NavigatorState> pumpTabs(WidgetTester tester) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: navigator,
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (built, _, _) {
                context = built;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      return navigator.currentState!;
    }

    testWidgets('a show is told the after-setup door opened the gate', (
      tester,
    ) async {
      await pumpTabs(tester);
      final show = _Show(10);
      expect(await AfterHomeGate([show]).settled(context), same(show));
      expect(show.doors, [AfterHomeDoor.afterSetup]);
    });

    testWidgets('one show per open through either door', (tester) async {
      await pumpTabs(tester);
      final show = _Show(10);
      final gate = AfterHomeGate([show]);
      await gate.arrived(context);
      expect(await gate.settled(context), isNull);
      expect(show.shown, 1);

      final later = AfterHomeGate([show]);
      await later.settled(context);
      expect(await later.arrived(context), isNull);
      expect(show.shown, 2);
    });

    testWidgets('each door asks whether it is plain', (tester) async {
      await pumpTabs(tester);
      final show = _Show(10);
      final asked = <AfterHomeDoor>[];
      final gate = AfterHomeGate(
        [show],
        plain: (door) {
          asked.add(door);
          return door == AfterHomeDoor.coldStart;
        },
      );
      expect(await gate.settled(context), isNull);
      expect(asked, [AfterHomeDoor.afterSetup]);
      expect(show.asked, 0);
    });

    testWidgets('Done when 5: nothing shows while something is open over '
        'Home, such as a sheet', (tester) async {
      final navigator = await pumpTabs(tester);
      unawaited(
        navigator.push(
          PageRouteBuilder<void>(pageBuilder: (_, _, _) => const SizedBox()),
        ),
      );
      await tester.pump();
      final show = _Show(10);
      expect(await AfterHomeGate([show]).settled(context), isNull);
      expect(show.shown, 0);
    });
  });

  testWidgets('nothing shows when no show is due', (tester) async {
    await pumpHome(tester);
    final gate = AfterHomeGate([_Show(10, due: false), _Show(20, due: false)]);
    expect(await gate.arrived(context), isNull);
  });
}

class _Show implements AfterHomeShow {
  _Show(this.order, {this.due = true, this.fails = false, this.answer});

  @override
  final int order;
  final bool due;
  final bool fails;
  final Completer<bool>? answer;
  int asked = 0;
  int shown = 0;
  final doors = <AfterHomeDoor>[];

  @override
  Future<bool> isDue() async {
    asked++;
    if (fails) throw StateError('cannot say');
    final answer = this.answer;
    if (answer != null) return answer.future;
    return due;
  }

  @override
  Future<void> show(BuildContext context, AfterHomeDoor door) async {
    shown++;
    doors.add(door);
  }
}
