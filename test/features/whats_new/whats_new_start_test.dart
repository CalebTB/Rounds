import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen_store.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';
import '../event/event_test_kit.dart';
import 'whats_new_test_kit.dart';

/// When What's new shows at start (whats-new-1, Builds 3, 4 and 14; Done
/// when 1, 2, 4, 5 and 6): on a plain cold start, as soon as Home's first
/// read is in under the launch, and never otherwise. The rule's own rows are in
/// `whats_new_rule_test.dart`.
void main() {
  late MemoryWhatsNewSeenStore store;
  late FakeWhatsNewOpener opener;

  setUp(() {
    store = MemoryWhatsNewSeenStore('1.5.0');
    opener = FakeWhatsNewOpener();
  });

  /// Starts the app cold as `main.dart` does, with Motion 25, the preview
  /// turned on ([on]) and the rule's answer at start ([due]).
  Future<void> coldStart(
    WidgetTester tester, {
    required FakeAuth auth,
    bool due = true,
    bool on = true,
    FakeCrewRepository? crew,
    FakeEventsRepository? events,
    FakePushMessages? pushes,
    Clock? clock,
    PhoneTimeZone? timeZone,
  }) async {
    usePhone(tester, everydayPhone);
    final fakes =
        appOnFakes(auth: auth, crew: crew, events: events, pushMessages: pushes)
            as ProviderScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides,
          startUpMotionProvider.overrideWithValue(true),
          if (on) whatsNewOnProvider.overrideWithValue(true),
          whatsNewSeenProvider.overrideWithValue(
            WhatsNewSeen(store: store, due: due),
          ),
          whatsNewReleaseProvider.overrideWithValue(sampleRelease()),
          whatsNewOpenerProvider.overrideWithValue(opener),
        ],
        child: fakes.child,
      ),
    );
  }

  testWidgets('Done when 1 and 6: due, a plain cold start opens the deck '
      'on Home, and records it as seen as it opens', (tester) async {
    await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
    await tester.pump();
    expect(opener.openings, isEmpty, reason: 'not under the launch cover');

    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(opener.openings, hasLength(1));
    expect(opener.openings.single.fromSettings, isFalse);
    expect(opener.openings.single.rise, isFalse, reason: 'a cold start');
    expect(opener.openings.single.release.version, '1.6.0');
    expect(store.version, '1.6.0');
  });

  testWidgets('due, the deck is opened while the launch still covers Home, '
      'so it is already there as the launch opens (Caleb, Dec 16)', (
    tester,
  ) async {
    await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
    final arrival = ProviderScope.containerOf(
      tester.element(find.byType(Router<Object>)),
    ).read(startUpArrivalProvider);
    var frames = 0;
    while (opener.openings.isEmpty && frames < 600) {
      await tester.pump(const Duration(milliseconds: 16));
      frames++;
    }
    expect(opener.openings, hasLength(1));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(
      arrival.cue?.value,
      isFalse,
      reason: 'the launch has not started to open onto Home yet',
    );
    await tester.pumpAndSettle();
    expect(opener.openings, hasLength(1));
  });

  testWidgets('Done when 1 and 4: coming back from the background never '
      'shows it again', (tester) async {
    await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
    await tester.pumpAndSettle();
    expect(opener.openings, hasLength(1));

    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(opener.openings, hasLength(1));
  });

  testWidgets('with Reduce Motion it still opens once Home is in', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
    await tester.pumpAndSettle();
    expect(opener.openings, hasLength(1));
  });

  testWidgets('Done when 2 and 3: not due, as on a new install or once '
      'seen, nothing opens', (tester) async {
    await coldStart(
      tester,
      auth: FakeAuth.signedInAs(testPeople.first),
      due: false,
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(opener.openings, isEmpty);
    expect(store.version, '1.5.0');
  });

  testWidgets('Done when 14: off until main.dart turns it on', (tester) async {
    await coldStart(
      tester,
      auth: FakeAuth.signedInAs(testPeople.first),
      on: false,
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(opener.openings, isEmpty);
  });

  testWidgets('Done when 4: an open by a push shows nothing, and the push '
      'still lands', (tester) async {
    final world = EventWorld(taylor);
    final id = world.friendsgiving();
    await coldStart(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      clock: world.clock,
      timeZone: zone,
      pushes: FakePushMessages(
        opened: PushTarget(kind: PushKind.reminder, eventId: id),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    expect(opener.openings, isEmpty);

    // Back on Home in the same open, its arrival ends: still nothing.
    GoRouter.of(tester.element(find.byType(EventScreen))).pop();
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
    expect(opener.openings, isEmpty);
    expect(store.version, '1.5.0', reason: 'still due on the next plain open');
  });

  testWidgets('Done when 4: a push tapped as Home arrives shows nothing', (
    tester,
  ) async {
    final world = EventWorld(taylor);
    final id = world.friendsgiving();
    final pushes = FakePushMessages();
    await coldStart(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      clock: world.clock,
      timeZone: zone,
      pushes: pushes,
    );
    await tester.pump();
    pushes.tap(PushTarget(kind: PushKind.reminder, eventId: id));
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    expect(opener.openings, isEmpty);
  });

  testWidgets('Done when 5: a start that goes through sign-in waits for '
      'the next plain open', (tester) async {
    final auth = FakeAuth.signedOut();
    await coldStart(tester, auth: auth);
    await tester.pumpAndSettle();
    expect(opener.openings, isEmpty);

    auth.emit(testPeople.first);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(opener.openings, isEmpty);
    expect(store.version, '1.5.0');
  });
}
