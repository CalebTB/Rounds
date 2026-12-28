// What the tests of Rounds+ in Group settings and of the pass page share:
// a phone in The Usuals and Work Friends, the boards' passes, and the way
// to each screen.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/config/plus_buy_open.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/plus/manage/manage_plus_row.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_crew_repository.dart';
import '../../../support/fake_event_photos.dart';
import '../../../support/fake_events_repository.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/fake_plus_store.dart';
import '../../../support/fake_time_zone.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// The boards' days, at noon in Central.
final since = DateTime.utc(2027, 1, 9, 18);
final renewsOn = DateTime.utc(2028, 1, 9, 18);

/// A pass of The Usuals that [buyer] bought, as [me] sees it. With
/// [gone] the buyer's account is.
GroupPass passOf(
  TestPerson buyer, {
  required TestPerson me,
  PassState state = PassState.active,
  PassPlan plan = PassPlan.yearly,
  bool renews = true,
  bool inGroup = true,
  bool gone = false,
  DateTime? until,
}) => GroupPass(
  state: state,
  plan: plan,
  buyerId: gone ? null : buyer.id,
  buyerName: gone ? null : buyer.firstName,
  isBuyer: !gone && buyer == me,
  buyerInGroup: !gone && inGroup,
  until: until ?? renewsOn,
  renews: renews,
  since: since,
);

/// [me]'s phone, in The Usuals, which Sam owns, and Work Friends, which
/// Jordan does. Neither has Rounds+ until [has], and neither has had an
/// event until [hadEvent].
class PlusPhone {
  PlusPhone({TestPerson? me, bool canBuy = true})
    : me = me ?? sam,
      store = FakePlusStore(canBuy: canBuy) {
    auth = FakeAuth.signedInAs(this.me);
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: clock);
    group = crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in testPeople) person.id],
    );
    other = crew.addGroup(name: 'Work Friends', members: [jordan.id, sam.id]);
  }

  final TestPerson me;
  final FakePlusStore store;
  late final FakeAuth auth;
  late final FakeCrewRepository crew;
  late final events = FakeEventsRepository.forCrew(
    crew,
    caller: () => auth.current?.id,
    clock: clock,
    zone: FakeTimeZone.central,
  );
  final clock = FakeClock(testToday);
  final limits = FakeGroupLimitsRepository();
  final passes = FakePassRepository();
  final photos = FakeEventPhotos.free();

  /// The Usuals and Work Friends.
  late final String group;
  late final String other;

  /// The Usuals has [pass], on the server and, once open, on the phone.
  void has(GroupPass pass) {
    passes.byGroup[group] = pass;
    limits.change(
      group,
      pass.state.isOn ? fakePlusGroupLimits : fakeFreeGroupLimits,
    );
  }

  /// Game night, in The Usuals, was two weeks ago.
  void hadEvent({bool cancelled = false}) => events.addEvent(
    groupId: group,
    creatorId: sam.id,
    title: 'Game night',
    start: const StartsOn(CalendarDay(2026, 11, 14)),
    cancelled: cancelled,
  );

  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool testPassOffered = false,
    List<Override> overrides = const [],
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    clock: clock,
    timeZone: FakeTimeZone.central,
    groupLimits: limits,
    passes: passes,
    plusStore: store,
    eventPhotos: photos,
    phone: phone,
    textScale: textScale,
    testPassOffered: testPassOffered,
    overrides: overrides,
  );

  /// Opens the app on [group]'s Group settings, over You.
  Future<void> openManage(
    WidgetTester tester, {
    String? group,
    Phone phone = everydayPhone,
    double textScale = 1,
    bool testPassOffered = false,
    List<Override> overrides = const [],
  }) async {
    await open(
      tester,
      phone: phone,
      textScale: textScale,
      testPassOffered: testPassOffered,
      overrides: overrides,
    );
    await goTo(tester, manageOf(group ?? this.group));
  }

  /// Opens the app on The Usuals' pass page, from its Group settings.
  Future<void> openPass(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool testPassOffered = false,
    List<Override> overrides = const [],
  }) async {
    await openManage(
      tester,
      phone: phone,
      textScale: textScale,
      testPassOffered: testPassOffered,
      overrides: overrides,
    );
    await tapAndSettle(tester, plusRow());
    expect(find.byType(PassScreen), findsOneWidget);
  }

  /// Which Buy screen is up, as that screen says it.
  PlusBuyOpen buying(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(ManagePlusRow)),
  ).read(plusBuyOpenProvider.notifier);
}

/// [group]'s Group settings, from Your groups on Home.
String manageOf(String group) =>
    AppRoutes.youGroupManageOn(AppRoutes.home, group);

Future<void> goTo(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(path);
  await tester.pumpAndSettle();
}

/// [finder] inside Rounds+'s place in Group settings.
Finder onPlus(Finder finder) =>
    find.descendant(of: find.byType(ManagePlusRow), matching: finder);

/// The Rounds+ row's word.
Finder plusRow() => onPlus(find.text(strings.plusPassRow));

/// [finder] on the pass page.
Finder onPass(Finder finder) =>
    find.descendant(of: find.byType(PassScreen), matching: finder);

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The words drawn under [within], top to bottom.
List<String> wordsIn(WidgetTester tester, Finder within) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: within, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan!.toPlainText(),
];
