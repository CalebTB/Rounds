// What the bring list screen's tests share: Friendsgiving in "The Usuals"
// with all seven test people, Sam hosting, a bring list held in memory as
// the server would keep it, and the way in from the router.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/data/bring_repository.dart';
import 'package:rounds/features/bring/models/bring_list.dart';
import 'package:rounds/features/bring/models/slot.dart';
import 'package:rounds/features/bring/screen/bring_screen.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';
import 'package:rounds/features/bring/widgets/bring_tile.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../event/event_test_kit.dart';

export '../event/event_test_kit.dart'
    show alex, casey, jordan, morgan, riley, sam, taylor, zone;

/// The bring list as the server keeps it, for one event: who may claim,
/// undo and remove what, as the claim functions decide. [loadFailure] and
/// [failNext] turn a read or the next change away; [holdLoads] and
/// [holdAdds] keep a read or an add waiting until they complete.
class HeldBringRepository implements BringRepository {
  HeldBringRepository({
    required this.caller,
    required this.eventId,
    required this.groupId,
    required this.hostId,
  });

  final String? Function() caller;
  final String eventId;
  final String groupId;
  final String hostId;
  final slots = <Slot>[];
  final adds = <String>[];

  BringFailure? loadFailure;
  BringFailure? failNext;
  Completer<void>? holdLoads;
  Completer<void>? holdAdds;
  var _made = 0;

  String get _me => caller()!;

  /// [label], added by [by] and claimed by [claimedBy] when given.
  String put(String label, {required TestPerson by, TestPerson? claimedBy}) {
    final made = ++_made;
    final id = 'slot-$made';
    slots.add(
      Slot(
        id: id,
        eventId: eventId,
        label: label,
        addedBy: by.id,
        createdAt: DateTime.utc(2026, 11, 1).add(Duration(minutes: made)),
        claimedBy: claimedBy?.id,
        claimedAt: claimedBy == null ? null : DateTime.utc(2026, 11, 2),
      ),
    );
    return id;
  }

  Slot slot(String label) => slots.firstWhere((s) => s.label == label);

  void claimAs(String label, TestPerson person) {
    final at = slots.indexOf(slot(label));
    slots[at] = slots[at].claimedAs(person.id, at: DateTime.utc(2026, 11, 3));
  }

  void _maybeFail() {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
  }

  int _at(String slotId) {
    final at = slots.indexWhere((s) => s.id == slotId);
    if (at < 0) throw const BringFailure(BringProblem.notFound);
    return at;
  }

  @override
  Future<BringList> load(String eventId, {required String personId}) async {
    await holdLoads?.future;
    final failure = loadFailure;
    if (failure != null) throw failure;
    return BringList.sorted(
      eventId: eventId,
      groupId: groupId,
      hostId: hostId,
      personId: personId,
      slots: slots,
    );
  }

  @override
  Future<Slot> add(String eventId, String label) async {
    adds.add(label);
    await holdAdds?.future;
    _maybeFail();
    put(label, by: testPeople.firstWhere((p) => p.id == _me));
    return slots.last;
  }

  @override
  Future<Slot> claim(String slotId) async {
    _maybeFail();
    final at = _at(slotId);
    if (!slots[at].isOpen) throw const BringFailure(BringProblem.taken);
    if (slots.any((s) => s.claimedBy == _me)) {
      throw const BringFailure(BringProblem.alreadyClaimed);
    }
    slots[at] = slots[at].claimedAs(_me, at: DateTime.utc(2026, 11, 3));
    return slots[at];
  }

  @override
  Future<void> undo(String slotId) async {
    _maybeFail();
    final at = _at(slotId);
    if (slots[at].claimedBy == _me) slots[at] = slots[at].claimedAs(null);
  }

  @override
  Future<void> remove(String slotId) async {
    _maybeFail();
    slots.removeAt(_at(slotId));
  }
}

/// Friendsgiving, its event page and its bring list, as [me] sees them.
class BringWorld {
  BringWorld(TestPerson me, {TestPerson? host}) : event = EventWorld(me) {
    final hostId = (host ?? sam).id;
    eventId = event.events.addEvent(
      groupId: event.groupId,
      creatorId: hostId,
      title: 'Friendsgiving',
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 11, 26), const ClockTime(17, 0)),
      ),
    );
    bring = HeldBringRepository(
      caller: () => event.auth.current?.id,
      eventId: eventId,
      groupId: event.groupId,
      hostId: hostId,
    );
  }

  final EventWorld event;
  late final String eventId;
  late final HeldBringRepository bring;

  /// The app on its fakes, with this bring list in place of the server's.
  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    usePhone(tester, phone);
    final app =
        appOnFakes(
              auth: event.auth,
              crew: event.crew,
              events: event.events,
              limits: event.limits,
              clock: event.clock,
              timeZone: zone,
              textScale: textScale,
            )
            as ProviderScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          bringRepositoryProvider.overrideWithValue(bring),
        ],
        child: app.child,
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the bring list straight from the router, inside the Events tab.
  Future<void> open(WidgetTester tester, {bool settle = true}) async {
    GoRouter.of(
      tester.element(find.byType(AppTabBar)),
    ).go(AppRoutes.bringOn(AppRoutes.events, eventId));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

/// [finder] on the bring list screen only.
Finder onBring(Finder finder) =>
    find.descendant(of: find.byType(BringScreen), matching: finder);

/// The tile for [label].
BringTile tileFor(WidgetTester tester, String label) => tester
    .widgetList<BringTile>(onBring(find.byType(BringTile)))
    .firstWhere((tile) => tile.label == label);

/// The tiles' labels, in the order they show.
List<String> tileLabels(WidgetTester tester) => [
  for (final tile in tester.widgetList<BringTile>(
    onBring(find.byType(BringTile)),
  ))
    tile.label,
];

/// Lets what a tap started finish and its toast rise in, short of the
/// toast's lifetime, which settling would run out.
Future<void> showToast(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
}
