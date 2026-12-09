// Done when: "A reminder lands on a locked iPhone and a locked Android
// phone, and tapping it opens the event." The phone's part: a tapped push
// opens what it is about, from closed or from the background, once the
// person is past setup, and never while nobody is signed in.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/push_taps.dart';
import 'package:rounds/core/navigation/route_gate.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/setup/notify_ask.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/notify/notify_screen.dart';

import '../../features/event/event_test_kit.dart';
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

const reminder = PushTarget(kind: PushKind.reminder, eventId: 'e1');
const drawn = PushTarget(kind: PushKind.santaDrawn, eventId: 'e1');
const santaNudge = PushTarget(kind: PushKind.santaNudge, eventId: 'e1');

const open = RouteGate(
  session: SessionState.signedIn,
  stage: SetupStage.ready,
  notify: NotifyAsk.settled,
);

void main() {
  group('PushTapOpener', () {
    late RouteGate gate;
    late List<String> went;
    late PushTapOpener opener;

    setUp(() {
      gate = open;
      went = [];
      opener = PushTapOpener(gate: () => gate, go: went.add);
    });

    test('opens the event page inside Home, or the Secret Santa once names '
        'are drawn; a Secret Santa nudge opens the event page, where it is '
        'answered under the RSVP', () {
      opener.open(reminder);
      opener.open(drawn);
      opener.open(santaNudge);
      expect(went, [
        AppRoutes.eventOn(AppRoutes.home, 'e1'),
        AppRoutes.santaOn(AppRoutes.home, 'e1'),
        AppRoutes.eventOn(AppRoutes.home, 'e1'),
      ]);
    });

    test(
      'waits while setup is under way, and opens once the tabs are open',
      () {
        for (final waiting in [
          const RouteGate(
            session: SessionState.signedIn,
            stage: SetupStage.checking,
          ),
          const RouteGate(
            session: SessionState.signedIn,
            stage: SetupStage.ready,
            notify: NotifyAsk.unknown,
          ),
          const RouteGate(
            session: SessionState.signedIn,
            stage: SetupStage.ready,
            notify: NotifyAsk.pending,
          ),
        ]) {
          gate = waiting;
          opener.open(reminder);
          opener.gateChanged();
          expect(went, isEmpty, reason: '$waiting');
        }
        gate = open;
        opener.gateChanged();
        expect(went, [AppRoutes.eventOn(AppRoutes.home, 'e1')]);
        opener.gateChanged();
        expect(went, hasLength(1), reason: 'it opens once');
      },
    );

    test('the latest tap wins while it waits', () {
      gate = const RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.checking,
      );
      opener.open(reminder);
      opener.open(const PushTarget(kind: PushKind.eventNew, eventId: 'e2'));
      gate = open;
      opener.gateChanged();
      expect(went, [AppRoutes.eventOn(AppRoutes.home, 'e2')]);
    });

    test('a tap while signed out or lapsed is let go', () {
      for (final session in [SessionState.signedOut, SessionState.lapsed]) {
        gate = RouteGate(session: session, stage: SetupStage.signedOut);
        opener.open(reminder);
      }
      gate = open;
      opener.gateChanged();
      expect(went, isEmpty);
    });

    test('a waiting tap is let go when the person signs out', () {
      gate = const RouteGate(
        session: SessionState.signedIn,
        stage: SetupStage.checking,
      );
      opener.open(reminder);
      gate = const RouteGate(
        session: SessionState.signedOut,
        stage: SetupStage.signedOut,
      );
      opener.gateChanged();
      gate = open;
      opener.gateChanged();
      expect(went, isEmpty);
    });
  });

  group('in the app', () {
    testWidgets('a push tapped in the background opens its event inside '
        'Home', (tester) async {
      final world = EventWorld(taylor);
      final id = world.friendsgiving();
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

      pushes.tap(PushTarget(kind: PushKind.reminder, eventId: id));
      await tester.pumpAndSettle();

      expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
      expect(find.byType(EventScreen), findsOneWidget);
      expect(onEvent(find.text('Friendsgiving')), findsWidgets);
    });

    testWidgets('a push that opened the app from closed opens its event', (
      tester,
    ) async {
      final world = EventWorld(taylor);
      final id = world.friendsgiving();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        clock: world.clock,
        timeZone: zone,
        pushMessages: FakePushMessages(
          opened: PushTarget(kind: PushKind.eventChanged, eventId: id),
        ),
      );

      expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
      expect(find.byType(EventScreen), findsOneWidget);
    });

    testWidgets('with Allow notifications still to answer, it opens after '
        'it', (tester) async {
      final world = EventWorld(taylor);
      final id = world.friendsgiving();
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        clock: world.clock,
        timeZone: zone,
        notifyAsk: FakeNotifyAskStore(wasAsked: false),
        pushMessages: FakePushMessages(
          opened: PushTarget(kind: PushKind.reminder, eventId: id),
        ),
      );
      expect(find.byType(NotifyScreen), findsOneWidget);

      await tester.tap(find.text(strings.notifyNotNow));
      await tester.pumpAndSettle();

      expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
    });

    testWidgets('a tap while signed out does nothing, even after signing in', (
      tester,
    ) async {
      final world = EventWorld(taylor);
      final id = world.friendsgiving();
      final auth = FakeAuth.signedOut();
      final pushes = FakePushMessages();
      await pumpApp(
        tester,
        auth: auth,
        crew: world.crew,
        events: world.events,
        clock: world.clock,
        timeZone: zone,
        pushMessages: pushes,
      );
      pushes.tap(PushTarget(kind: PushKind.reminder, eventId: id));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);

      auth.emit(taylor);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.home);
    });
  });
}
