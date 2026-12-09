// The event page's Bring list card (MvpEvent; Sprint 12): "Bring list"
// with how much is claimed, the list's first two tiles, Claim and Undo in
// place with a toast when they don't save, and a tap elsewhere opening
// the Bring list screen inside the tab. Its heading alone while the list
// loads or can't.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/data/bring_repository.dart';
import 'package:rounds/features/bring/models/bring_list.dart';
import 'package:rounds/features/bring/models/slot.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';
import 'package:rounds/features/bring/widgets/bring_row.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/event/bring_event_card.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show strings;

const eventId = 'friendsgiving';
const groupId = 'crew';
const me = 'casey';
const jordan = 'jordan';
const priya = 'priya';
final at = DateTime.utc(2026, 11, 1);

/// The Bring list screen, as the router stands it in.
const bringScreen = ValueKey('bring screen');

Slot slot(String id, String label, {String? claimedBy}) => Slot(
  id: id,
  eventId: eventId,
  label: label,
  addedBy: jordan,
  createdAt: at,
  claimedBy: claimedBy,
);

CrewMember member(String id, String name, int order) => CrewMember(
  id: id,
  firstName: name,
  birthMonth: 1,
  birthDay: 1,
  role: order == 0 ? CrewRole.owner : CrewRole.member,
  joinedAt: at,
  joinOrder: order,
);

final crew = CrewGroup(
  id: groupId,
  name: 'Crew',
  ownerId: jordan,
  members: [
    member(jordan, 'Jordan', 0),
    member(priya, 'Priya', 1),
    member(me, 'Casey', 2),
  ],
);

/// The bring list as the server holds it, for the card's tests.
class FakeBring implements BringRepository {
  FakeBring(this.slots);

  List<Slot> slots;

  /// Held open while set, so the list stays loading.
  Completer<void>? hold;
  bool failLoad = false;

  /// What the next claim or Undo fails with, once.
  BringProblem? nextProblem;

  /// Who wins the next claim first, when it fails as taken.
  String? winner;
  final claims = <String>[];
  final undos = <String>[];

  @override
  Future<BringList> load(String eventId, {required String personId}) async {
    await hold?.future;
    if (failLoad) throw const BringFailure(BringProblem.unreachable);
    return BringList(
      eventId: eventId,
      groupId: groupId,
      hostId: jordan,
      personId: personId,
      slots: slots,
    );
  }

  @override
  Future<Slot> claim(String slotId) async {
    claims.add(slotId);
    _fail(slotId);
    return _set(slotId, me);
  }

  @override
  Future<void> undo(String slotId) async {
    undos.add(slotId);
    _fail(slotId);
    _set(slotId, null);
  }

  void _fail(String slotId) {
    final problem = nextProblem;
    if (problem == null) return;
    nextProblem = null;
    if (winner != null) _set(slotId, winner);
    throw BringFailure(problem);
  }

  Slot _set(String slotId, String? personId) {
    late Slot changed;
    slots = [
      for (final s in slots)
        if (s.id == slotId) changed = s.claimedAs(personId, at: at) else s,
    ];
    return changed;
  }

  @override
  Future<Slot> add(String eventId, String label) => throw UnimplementedError();

  @override
  Future<void> remove(String slotId) => throw UnimplementedError();
}

/// Turkey (Jordan's), Cranberry sauce (open), then two more.
FakeBring friendsgiving() => FakeBring([
  slot('turkey', 'Turkey', claimedBy: jordan),
  slot('cranberry', 'Cranberry sauce'),
  slot('rolls', 'Rolls', claimedBy: priya),
  slot('pie', 'Pie'),
]);

List<Override> overrides(FakeBring bring) => [
  currentPersonProvider.overrideWithValue(const SignedInPerson(id: me)),
  bringRepositoryProvider.overrideWithValue(bring),
  crewGroupProvider.overrideWith((ref, id) async => crew),
];

Future<void> pumpCard(
  WidgetTester tester,
  FakeBring bring, {
  double width = 390,
  double textScale = 1,
}) async {
  await pumpComponent(
    tester,
    ProviderScope(
      overrides: overrides(bring),
      child: const BringEventCard(eventId: eventId),
    ),
    width: width,
    textScale: textScale,
    around: (page) => ToastHost(child: page),
  );
  await tester.pumpAndSettle();
}

Finder rowOf(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(BringRow));

/// The Claim button on [label]'s row.
Finder claimOn(String label) =>
    find.descendant(of: rowOf(label), matching: find.text(strings.bringClaim));

void main() {
  testWidgets('it says how much is claimed and shows every thing as a row, '
      'up to four', (tester) async {
    await pumpCard(tester, friendsgiving());
    expect(find.text(strings.eventBringTitle), findsOneWidget);
    expect(find.text(strings.bringClaimedCount(2, 4)), findsOneWidget);
    expect(find.byType(BringRow), findsNWidgets(4));
    for (final label in ['Turkey', 'Cranberry sauce', 'Rolls', 'Pie']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (var more = 1; more <= 4; more++) {
      expect(find.text(strings.eventBringMore(more)), findsNothing);
    }
    expect(
      find.descendant(of: rowOf('Turkey'), matching: find.text('Jordan')),
      findsOneWidget,
    );
    expect(tester.widget<BringRow>(rowOf('Turkey')).inCard, isTrue);
    expect(tester.widget<BringRow>(rowOf('Turkey')).onRemove, isNull);
    expect(
      tester.getRect(find.byType(BringRow).first).top -
          tester.getRect(find.text(strings.eventBringTitle)).bottom,
      greaterThanOrEqualTo(AppSpacing.space2),
    );
  });

  testWidgets('past four things, the first four show and then how many more', (
    tester,
  ) async {
    await pumpCard(
      tester,
      FakeBring([
        ...friendsgiving().slots,
        slot('ice', 'Ice'),
        slot('napkins', 'Napkins', claimedBy: priya),
      ]),
    );
    expect(find.byType(BringRow), findsNWidgets(4));
    expect(find.text('Ice'), findsNothing);
    expect(find.text('Napkins'), findsNothing);
    expect(find.text(strings.eventBringMore(2)), findsOneWidget);
    expect(
      tester.getRect(find.text(strings.eventBringMore(2))).top,
      greaterThanOrEqualTo(tester.getRect(find.byType(BringRow).last).bottom),
    );
  });

  testWidgets('the heading is heard as a heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCard(tester, friendsgiving());
    expect(
      tester.getSemantics(find.text(strings.eventBringTitle)),
      isSemantics(label: strings.eventBringTitle, isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('an empty list says "Nothing yet", with no rows', (tester) async {
    await pumpCard(tester, FakeBring([]));
    expect(find.text(strings.eventBringNothingYet), findsOneWidget);
    expect(find.byType(BringRow), findsNothing);
  });

  testWidgets('while it loads, and when it fails, the heading is alone', (
    tester,
  ) async {
    final bring = friendsgiving()..hold = Completer<void>();
    await pumpComponent(
      tester,
      ProviderScope(
        overrides: overrides(bring),
        child: const BringEventCard(eventId: eventId),
      ),
    );
    await tester.pump();
    expect(find.text(strings.eventBringTitle), findsOneWidget);
    expect(find.textContaining('claimed'), findsNothing);
    expect(find.byType(BringRow), findsNothing);

    bring
      ..failLoad = true
      ..hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text(strings.eventBringTitle), findsOneWidget);
    expect(find.byType(BringRow), findsNothing);
  });

  testWidgets('Claim on the card makes the row yours at once, and saves', (
    tester,
  ) async {
    final bring = friendsgiving();
    await pumpCard(tester, bring);
    await tester.tap(claimOn('Cranberry sauce'));
    await tester.pump();
    expect(bring.claims, ['cranberry']);
    expect(find.text(strings.bringClaimedCount(3, 4)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: rowOf('Cranberry sauce'),
        matching: find.text(strings.bringYou),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.bringClaim), findsNothing);

    await tester.tap(find.text(strings.bringUndo));
    await tester.pumpAndSettle();
    expect(bring.undos, ['cranberry']);
    expect(claimOn('Cranberry sauce'), findsOneWidget);
    expect(claimOn('Pie'), findsOneWidget);
    expect(find.text(strings.bringClaimedCount(2, 4)), findsOneWidget);
  });

  testWidgets("a claim that doesn't save goes back, with a toast and "
      'Retry', (tester) async {
    final bring = friendsgiving()..nextProblem = BringProblem.unreachable;
    await pumpCard(tester, bring);
    await tester.tap(claimOn('Cranberry sauce'));
    await tester.pumpAndSettle();
    expect(find.text(strings.bringCouldntSave), findsOneWidget);
    expect(claimOn('Cranberry sauce'), findsOneWidget);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(bring.claims, ['cranberry', 'cranberry']);
    expect(find.text(strings.bringYou), findsOneWidget);
  });

  testWidgets('a friend who claimed it first takes the row, and the toast '
      'names them', (tester) async {
    final bring = friendsgiving()
      ..nextProblem = BringProblem.taken
      ..winner = priya;
    await pumpCard(tester, bring);
    await tester.tap(claimOn('Cranberry sauce'));
    // The toast is up; settling would wait out its lifetime too.
    await tester.pump();
    await tester.pump(AppDurations.durationBase);
    await tester.pump(AppDurations.durationBase);
    expect(find.text(strings.bringTakenBy('Priya')), findsOneWidget);
    expect(
      find.descendant(
        of: rowOf('Cranberry sauce'),
        matching: find.text('Priya'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a tap elsewhere on the card opens the Bring list inside the '
      'tab', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.events,
      routes: [
        GoRoute(
          path: AppRoutes.events,
          builder: (context, state) =>
              const Scaffold(body: BringEventCard(eventId: eventId)),
          routes: [
            GoRoute(
              path: AppRoutes.bringPattern,
              builder: (context, state) => const Scaffold(key: bringScreen),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(friendsgiving()),
        child: MaterialApp.router(
          theme: AppTheme.light,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventBringTitle));
    await tester.pumpAndSettle();
    // The screen is only under the Events tab's root, at bringPattern.
    expect(find.byKey(bringScreen), findsOneWidget);
  });

  testWidgets('it holds at the largest text on the small phone', (
    tester,
  ) async {
    await pumpCard(tester, friendsgiving(), width: smallPhone, textScale: 3.1);
    expect(tester.takeException(), isNull);
    expect(find.text(strings.bringClaimedCount(2, 4)), findsOneWidget);
  });
}
