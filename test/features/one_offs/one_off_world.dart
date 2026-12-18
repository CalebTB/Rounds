import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/links/incoming_links.dart';
import 'package:rounds/core/navigation/app_router.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/widgets/tab_bar/tab_bar_tab.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/groups/selector/group_selector_pill.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_last_group_store.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_share_sheet.dart';
import '../../support/fake_one_offs_repository.dart';
import '../../support/fake_profile_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final priya = testPeople[2];

/// Sam's one-offs (Sprint 17), with Sam in The Usuals unless [inGroup] is
/// false: Sam hosts "Sam's 30th", three days on; is a claimed guest on
/// Jordan's "Maya's housewarming", a week on; and hosted "Game night at
/// mine", two days ago, which is over. On the housewarming Jordan hosts
/// and is going, Priya is going with one, and Alex, a web guest, is maybe.
class OneOffWorld {
  OneOffWorld({bool inGroup = true}) {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(
      name: 'The Usuals',
      members: [jordan.id, if (inGroup) sam.id, priya.id],
    );
    events = FakeEventsRepository.forCrew(crew, caller: () => auth.current?.id);
    oneOffs = FakeOneOffsRepository(caller: () => auth.current?.id);
    birthday = _oneOff(sam.id, 'Sam’s 30th', days: 3);
    housewarming = _oneOff(jordan.id, 'Maya’s housewarming', days: 7);
    gameNight = _oneOff(sam.id, 'Game night at mine', days: -2);
    events.oneOffGuests[housewarming] = {sam.id, priya.id};
    events
      ..putAnswer(housewarming, jordan.id, RsvpResponse.going)
      ..putAnswer(housewarming, priya.id, RsvpResponse.going, guests: 1);
    oneOffs.oneOffs[sam.id] = [
      _row(birthday, 'Sam’s 30th', days: 3, host: true),
      _row(housewarming, 'Maya’s housewarming', days: 7, host: false),
      _row(gameNight, 'Game night at mine', days: -2, host: true),
    ];
    oneOffs.people[birthday] = [_account(sam.id, 'Sam', host: true)];
    oneOffs.people[gameNight] = [_account(sam.id, 'Sam', host: true)];
    oneOffs.people[housewarming] = [
      _account(jordan.id, 'Jordan', host: true, answer: RsvpResponse.going),
      _account(sam.id, 'Sam'),
      _account(
        priya.id,
        'Priya',
        answer: RsvpResponse.going,
        plusOnes: 1,
        guest: true,
      ),
      const EventPerson(
        kind: EventPersonKind.guest,
        guestId: 'guest-alex',
        displayName: 'Alex',
        isHost: false,
        answer: RsvpResponse.maybe,
        answeredByLink: true,
      ),
    ];
  }

  final auth = FakeAuth.signedInAs(sam);
  final lastGroup = FakeLastGroupStore();
  final share = FakeShareSheet();
  final browser = FakeLinkOpener();
  final online = FakeOnlineStatus();
  late final money = FakeMoneyRepository(me: () => auth.current?.id);
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final FakeOneOffsRepository oneOffs;
  late final String usuals;
  late final String birthday;
  late final String housewarming;
  late final String gameNight;

  static DateTime _at(int days) => testToday.add(Duration(days: days));

  String _oneOff(String host, String title, {required int days}) =>
      events.addEvent(
        groupId: null,
        creatorId: host,
        title: title,
        start: StartsAt(_at(days)),
      );

  OneOff _row(
    String id,
    String title, {
    required int days,
    required bool host,
  }) => OneOff(
    eventId: id,
    title: title,
    startsAt: _at(days).toUtc(),
    endsAt: _at(days + 1).toUtc(),
    timeZone: 'UTC',
    muted: false,
    isHost: host,
  );

  static EventPerson _account(
    String id,
    String name, {
    bool host = false,
    RsvpResponse? answer,
    int plusOnes = 0,
    bool guest = false,
  }) => EventPerson(
    kind: guest ? EventPersonKind.guest : EventPersonKind.member,
    userId: id,
    guestId: guest ? 'guest-$id' : null,
    displayName: name,
    isHost: host,
    answer: answer,
    plusOnes: plusOnes,
  );

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    IncomingLinks? incomingLinks,
    FakeProfileRepository? profiles,
    List<Override> overrides = const [],
  }) => pumpApp(
    tester,
    auth: auth,
    profiles: profiles,
    crew: crew,
    events: events,
    oneOffs: oneOffs,
    lastGroup: lastGroup,
    share: share,
    links: browser,
    online: online,
    money: money,
    incomingLinks: incomingLinks,
    overrides: overrides,
    phone: phone,
    textScale: textScale,
  );
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppShell)));

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(AppShell)));

/// The app's router, whether or not the tabs show.
GoRouter routerOfApp(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(App)),
).read(routerProvider);

String locationOf(WidgetTester tester) =>
    routerOf(tester).routerDelegate.currentConfiguration.uri.path;

/// The pill in the top bar of the tab on screen.
Finder get pill => find.byType(GroupSelectorPill).hitTestable();

/// Opens the selector's menu and taps [name] in it.
Future<void> pickInMenu(WidgetTester tester, String name) async {
  await tester.tap(pill);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

/// The tab bar's tab labelled [label].
Finder tabLabelled(String label) =>
    find.descendant(of: find.byType(TabBarTab), matching: find.text(label));

/// Taps the tab labelled [label].
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(tabLabelled(label));
  await tester.pumpAndSettle();
}

/// Taps your profile circle in the top bar, opening Your profile inside the
/// tab: a one-off has no Settings tab, so its Mute and Leave are there
/// (Caleb, Dec 12).
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byType(AccountButton).hitTestable().first);
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
