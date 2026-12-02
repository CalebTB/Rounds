// Sprint 10's pushes, tapped: a new cost opens its Expense screen inside
// Home, a balance nudge Settle up with whoever nudged inside Home, and a
// balance marked paid the Money tab.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/push_taps.dart';
import 'package:rounds/core/navigation/route_gate.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/setup/notify_ask.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money_tab/money_screen.dart';
import 'package:rounds/features/settle/settle_screen.dart';

import '../../features/event/event_test_kit.dart';
import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

const open = RouteGate(
  session: SessionState.signedIn,
  stage: SetupStage.ready,
  notify: NotifyAsk.settled,
);

void main() {
  test('each money push opens its place', () {
    final went = <String>[];
    final opener = PushTapOpener(gate: () => open, go: went.add);
    opener
      ..open(
        const PushTarget(
          kind: PushKind.expenseNew,
          eventId: 'e1',
          expenseId: 'x1',
        ),
      )
      ..open(const PushTarget(kind: PushKind.balanceNudge, personId: 'p1'))
      ..open(const PushTarget(kind: PushKind.balancePaid));
    expect(went, [
      AppRoutes.expenseOn(AppRoutes.home, 'x1'),
      AppRoutes.settleOn(AppRoutes.home, 'p1'),
      AppRoutes.money,
    ]);
  });

  Future<FakePushMessages> pump(WidgetTester tester) async {
    final world = EventWorld(taylor);
    final pushes = FakePushMessages();
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      clock: world.clock,
      timeZone: zone,
      pushMessages: pushes,
    );
    expect(routerPath(tester), AppRoutes.home);
    return pushes;
  }

  testWidgets('a new cost\'s push opens its Expense screen inside Home', (
    tester,
  ) async {
    final pushes = await pump(tester);
    pushes.tap(
      const PushTarget(
        kind: PushKind.expenseNew,
        eventId: 'friendsgiving',
        expenseId: 'groceries',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.expenseOn(AppRoutes.home, 'groceries'),
    );
    expect(find.byType(ExpenseScreen), findsOneWidget);
  });

  testWidgets('a balance nudge\'s push opens Settle up with whoever nudged '
      'inside Home', (tester) async {
    final pushes = await pump(tester);
    pushes.tap(PushTarget(kind: PushKind.balanceNudge, personId: jordan.id));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.home, jordan.id));
    expect(find.byType(SettleScreen), findsOneWidget);
  });

  testWidgets('a balance marked paid opens the Money tab', (tester) async {
    final pushes = await pump(tester);
    pushes.tap(const PushTarget(kind: PushKind.balancePaid));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.money);
    expect(find.byType(MoneyScreen), findsOneWidget);
  });
}
