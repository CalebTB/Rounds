import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/day/birthday_day_providers.dart';
import 'package:rounds/features/birthday/day/envelope_memory.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen_store.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_pushes.dart';
import '../../../support/router_path.dart';
import '../../whats_new/whats_new_test_kit.dart';
import 'day_kit.dart';

/// Where the envelope comes up in the app (bday-1, Builds 13; Done when
/// 8): on a plain cold start through the after-Home gate, ahead of a due
/// What's new; and on a later landing on Home, by coming back to the app
/// or by a push tap, once per card.
void main() {
  late FakeBirthdayRepository birthdays;
  late FakeCardOpener cards;
  late FakeWhatsNewOpener whatsNew;
  late FakePushMessages pushes;
  late MemoryEnvelopeMemory memory;

  final me = testPeople.first.id;

  /// A card sent to the signed-in person today, from a group of theirs.
  BirthdayCard cardToday(String planId) => BirthdayCard(
    planId: planId,
    groupId: 'group-$planId',
    groupName: 'The Usuals',
    birthday: priyaBirthday,
    notes: priyaCardNotes,
  );

  setUp(() {
    birthdays = FakeBirthdayRepository(caller: () => me);
    cards = FakeCardOpener();
    whatsNew = FakeWhatsNewOpener();
    pushes = FakePushMessages();
    memory = MemoryEnvelopeMemory();
  });

  Future<void> coldStart(WidgetTester tester) async {
    usePhone(tester, everydayPhone);
    final fakes =
        appOnFakes(
              auth: FakeAuth.signedInAs(testPeople.first),
              birthdays: birthdays,
              pushMessages: pushes,
            )
            as ProviderScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides,
          startUpMotionProvider.overrideWithValue(true),
          whatsNewOnProvider.overrideWithValue(true),
          whatsNewSeenProvider.overrideWithValue(
            WhatsNewSeen(store: MemoryWhatsNewSeenStore('1.5.0'), due: true),
          ),
          whatsNewReleaseProvider.overrideWithValue(sampleRelease()),
          whatsNewOpenerProvider.overrideWithValue(whatsNew),
          birthdayCardOpenerProvider.overrideWithValue(cards),
          envelopeMemoryProvider.overrideWithValue(memory),
        ],
        child: fakes.child,
      ),
    );
    await tester.pumpAndSettle();
  }

  void leaveAndComeBack(WidgetTester tester) {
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
  }

  testWidgets('Done when 8: on a plain cold start on their birthday the '
      'envelope comes up before What’s new, which waits', (tester) async {
    birthdays.today[me] = [cardToday('plan-1')];
    await coldStart(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(cards.opens.map((o) => o.planId), ['plan-1']);
    expect(cards.opens.single.fromWindow, isFalse);
    expect(whatsNew.openings, isEmpty);
    expect(await memory.shown(me), {'plan-1'});
  });

  testWidgets('Done when 8: in two groups, two envelopes, one after the '
      'other', (tester) async {
    birthdays.today[me] = [cardToday('plan-1'), cardToday('plan-2')];
    await coldStart(tester);

    expect(cards.opens.map((o) => o.planId), ['plan-1', 'plan-2']);
    expect(whatsNew.openings, isEmpty);
  });

  testWidgets('with no card, the start is What’s new’s as before', (
    tester,
  ) async {
    await coldStart(tester);
    expect(cards.opens, isEmpty);
    expect(whatsNew.openings, hasLength(1));
  });

  testWidgets('Done when 8: coming back to the app on Home doesn’t bring '
      'it up again', (tester) async {
    birthdays.today[me] = [cardToday('plan-1')];
    await coldStart(tester);
    expect(cards.opens, hasLength(1));

    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(cards.opens, hasLength(1));
  });

  testWidgets('Done when 8: a card that came while the app was away comes '
      'up when it comes back to Home', (tester) async {
    await coldStart(tester);
    expect(cards.opens, isEmpty);

    birthdays.today[me] = [cardToday('plan-1')];
    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
    expect(cards.opens.map((o) => o.planId), ['plan-1']);

    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(cards.opens, hasLength(1), reason: 'once per card');
  });

  testWidgets('coming back to another screen waits until Home is reached', (
    tester,
  ) async {
    await coldStart(tester);
    GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.crew);
    await tester.pumpAndSettle();

    birthdays.today[me] = [cardToday('plan-1')];
    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(cards.opens, isEmpty, reason: 'not over the Crew tab');

    GoRouter.of(
      tester.element(find.byType(HomeScreen, skipOffstage: false)),
    ).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(cards.opens.map((o) => o.planId), ['plan-1']);
  });

  testWidgets('Done when 8: a tap on the card push lands on Home with the '
      'envelope up', (tester) async {
    await coldStart(tester);
    GoRouter.of(tester.element(find.byType(HomeScreen))).go(AppRoutes.crew);
    await tester.pumpAndSettle();

    birthdays.today[me] = [cardToday('plan-1')];
    pushes.tap(const PushTarget(kind: PushKind.birthdayCard, planId: 'plan-1'));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
    expect(cards.opens.map((o) => o.planId), ['plan-1']);
  });

  testWidgets('Done when 8: a cold start from the card push brings it up '
      'through the gate, once', (tester) async {
    birthdays.today[me] = [cardToday('plan-1')];
    pushes = FakePushMessages(
      opened: const PushTarget(kind: PushKind.birthdayCard, planId: 'plan-1'),
    );
    await coldStart(tester);
    expect(routerPath(tester), AppRoutes.home);
    expect(cards.opens.map((o) => o.planId), ['plan-1']);
  });
}
