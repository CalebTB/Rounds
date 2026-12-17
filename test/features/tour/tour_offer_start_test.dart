import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/after_home/after_setup_wait.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/brought_back.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/home/arrival_welcome.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen_store.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';
import 'package:rounds/features/tour/tour_memory.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/router_path.dart';
import '../home/home_support.dart';
import '../whats_new/whats_new_test_kit.dart';
import 'tour_when_kit.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

/// When the tour's offer shows (tour-1, Builds 1 to 4; Done when 1 to 6):
/// once, on the first Home after a first group, a beat after "You're in"
/// has gone, rising; or, if that open passed, already there on the next
/// plain cold start; and never to anyone else. The rule's own rows are in
/// `tour_offer_rule_test.dart`.
void main() {
  late MemoryTourMemory memory;
  late FakeTourOfferOpener opener;

  setUp(() {
    memory = MemoryTourMemory();
    opener = FakeTourOfferOpener();
  });

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

  /// Taylor on Join or start a group, with a profile and no group yet,
  /// with the tour's seams on fakes ([tour], or the offer on with one stop
  /// that shows).
  Future<void> pumpOnJoin(WidgetTester tester, {List<Override>? tour}) async {
    final auth = FakeAuth.signedInAs(taylor);
    await pumpApp(
      tester,
      auth: auth,
      profiles: FakeProfileRepository(withProfile: [taylor.id]),
      crew: HomeCrew(caller: () => auth.current?.id),
      overrides: tour ?? tourOn(memory: memory, opener: opener),
    );
    expect(find.byType(HomeScreen), findsNothing);
  }

  /// What Join or start's Create does: start The Usuals and tell the gate,
  /// as joining by code or link and making a crew from a one-off do too.
  /// Returns once Home's content first shows.
  Future<void> startTheUsuals(WidgetTester tester) async {
    final container = containerOf(tester);
    final id = await container
        .read(crewRepositoryProvider)
        .startGroup('The Usuals');
    container.read(setupGateProvider.notifier).groupEntered(id);
    for (var i = 0; i < 5 && find.byType(ArrivalWelcome).evaluate().isEmpty;) {
      await tester.pump();
      i++;
    }
    expect(find.byType(ArrivalWelcome), findsOneWidget);
  }

  /// From Home's content showing to the door opening: the toast's rise,
  /// its three seconds, its slide away and a beat (Motion 47).
  final opensAfter = afterSetupWait(
    toastWait:
        AppDurations.durationFast +
        AppDurations.durationStagger * 3 +
        AppDurations.durationBase,
    reduceMotion: false,
  );
  const aMoment = Duration(milliseconds: 1);

  /// Lets [time] pass a frame at a time, so each motion and timer on the
  /// way plays out as on a phone.
  Future<void> pass(WidgetTester tester, Duration time) async {
    const frame = Duration(milliseconds: 16);
    var left = time;
    while (left > frame) {
      await tester.pump(frame);
      left -= frame;
    }
    await tester.pump(left);
  }

  final youreIn = strings.homeNewYoureIn('The Usuals');

  group('after setup', () {
    testWidgets('Done when 1: a first group owes the offer, and it rises a '
        'beat after "You\'re in" has gone, once', (tester) async {
      await pumpOnJoin(tester);
      expect(await memory.state(taylor.id), TourOfferState.none);
      await startTheUsuals(tester);
      expect(await memory.state(taylor.id), TourOfferState.due);

      await pass(tester, opensAfter - aMoment);
      expect(opener.doors, isEmpty, reason: 'not before the beat is over');
      await tester.pump(aMoment * 2);
      await tester.pump();
      expect(find.text(youreIn), findsNothing, reason: 'the toast has gone');
      expect(opener.doors, [AfterHomeDoor.afterSetup], reason: 'it rises');
      expect(
        await memory.state(taylor.id),
        TourOfferState.done,
        reason: 'done the moment it appears',
      );

      // Home again in the same open: nothing more.
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      router.go(AppRoutes.events);
      await tester.pumpAndSettle();
      router.go(AppRoutes.home);
      await tester.pump(opensAfter * 2);
      await tester.pumpAndSettle();
      expect(opener.doors, hasLength(1));
    });

    testWidgets('Done when 2: a link that brought the app up to join still '
        'gets it, since only a push or link after Home arrived counts', (
      tester,
    ) async {
      await pumpOnJoin(tester);
      containerOf(tester).read(broughtBackProvider).mark();
      await startTheUsuals(tester);
      await pass(tester, opensAfter + aMoment);
      await tester.pump();
      expect(opener.doors, [AfterHomeDoor.afterSetup]);
    });

    testWidgets('Done when 4: a push tapped before the beat is over shows '
        'nothing, and it is still owed for the next plain open', (
      tester,
    ) async {
      await pumpOnJoin(tester);
      await startTheUsuals(tester);
      await pass(tester, opensAfter ~/ 2);
      containerOf(tester).read(broughtBackProvider).mark();
      await pass(tester, opensAfter);
      await tester.pump();
      expect(opener.doors, isEmpty);
      expect(await memory.state(taylor.id), TourOfferState.due);
    });

    testWidgets('Home left before the beat is over: nothing on this open', (
      tester,
    ) async {
      await pumpOnJoin(tester);
      await startTheUsuals(tester);
      await pass(tester, opensAfter ~/ 2);
      GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.events);
      await pass(tester, opensAfter);
      await tester.pump();
      expect(opener.doors, isEmpty);
      expect(await memory.state(taylor.id), TourOfferState.due);
    });

    testWidgets('no stop can show: no offer, and it waits', (tester) async {
      await pumpOnJoin(
        tester,
        tour: tourOn(
          memory: memory,
          opener: opener,
          stops: [sampleStop(shows: false)],
        ),
      );
      await startTheUsuals(tester);
      await pass(tester, opensAfter + aMoment);
      await tester.pump();
      expect(opener.doors, isEmpty);
      expect(await memory.state(taylor.id), TourOfferState.due);
    });

    testWidgets('Done when 3: a second group later shows nothing', (
      tester,
    ) async {
      await pumpApp(
        tester,
        auth: FakeAuth.signedInAs(sam),
        overrides: tourOn(memory: memory, opener: opener),
      );
      await startTheUsuals(tester);
      await pass(tester, opensAfter + aMoment);
      await tester.pumpAndSettle();
      expect(await memory.state(sam.id), TourOfferState.none);
      expect(opener.doors, isEmpty);
    });

    testWidgets('off until main.dart turns it on', (tester) async {
      await pumpOnJoin(
        tester,
        tour: tourOn(memory: memory, opener: opener, on: false),
      );
      await startTheUsuals(tester);
      await pass(tester, opensAfter + aMoment);
      await tester.pumpAndSettle();
      expect(opener.doors, isEmpty);
    });
  });

  group('at a cold start', () {
    /// Starts the app cold as `main.dart` does, with Motion 25, signed in
    /// as [person], and What's new due when [whatsNewDue].
    Future<void> coldStart(
      WidgetTester tester, {
      required TestPerson person,
      bool whatsNewDue = false,
      MemoryWhatsNewSeenStore? whatsNewStore,
      void Function(ProviderContainer container)? before,
    }) async {
      usePhone(tester, everydayPhone);
      final fakes =
          appOnFakes(auth: FakeAuth.signedInAs(person)) as ProviderScope;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...fakes.overrides,
            startUpMotionProvider.overrideWithValue(true),
            ...tourOn(memory: memory, opener: opener),
            whatsNewOnProvider.overrideWithValue(true),
            whatsNewSeenProvider.overrideWithValue(
              WhatsNewSeen(
                store: whatsNewStore ?? MemoryWhatsNewSeenStore('1.5.0'),
                due: whatsNewDue,
              ),
            ),
            whatsNewReleaseProvider.overrideWithValue(sampleRelease()),
            whatsNewOpenerProvider.overrideWithValue(FakeWhatsNewOpener()),
          ],
          child: fakes.child,
        ),
      );
      before?.call(
        ProviderScope.containerOf(tester.element(find.byType(Router<Object>))),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Done when 4: owed from an open that closed too soon, the '
        'next plain cold start has it already there, nothing rising', (
      tester,
    ) async {
      await memory.markDue(sam.id);
      await coldStart(tester, person: sam);
      expect(routerPath(tester), AppRoutes.home);
      expect(opener.doors, [AfterHomeDoor.coldStart]);
      expect(await memory.state(sam.id), TourOfferState.done);
    });

    testWidgets('Done when 4: an open by a push or a link shows nothing, '
        'and it is still owed', (tester) async {
      await memory.markDue(sam.id);
      await coldStart(
        tester,
        person: sam,
        before: (container) => container.read(broughtBackProvider).mark(),
      );
      expect(opener.doors, isEmpty);
      expect(await memory.state(sam.id), TourOfferState.due);
    });

    testWidgets('Done when 4: coming back from the background never shows '
        'it', (tester) async {
      await coldStart(tester, person: sam);
      await memory.markDue(sam.id);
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
      expect(opener.doors, isEmpty);
    });

    testWidgets('Done when 3: signed in on a new phone already in a group, '
        'or updated from a version without the tour: nothing', (tester) async {
      await coldStart(tester, person: sam);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(opener.doors, isEmpty);
    });

    testWidgets('Done when 6: with What\'s new due too, the offer shows and '
        'What\'s new waits for the next plain open', (tester) async {
      final store = MemoryWhatsNewSeenStore('1.5.0');
      await memory.markDue(sam.id);
      await coldStart(
        tester,
        person: sam,
        whatsNewDue: true,
        whatsNewStore: store,
      );
      expect(opener.doors, [AfterHomeDoor.coldStart]);
      expect(store.version, '1.5.0', reason: 'still due next time');
    });
  });
}
