// The boards' sample world, shared by the shots of Home, Events and the
// tabs around them: Sam signed in, in The Usuals with all seven test
// people, on a clock at noon on Saturday, Nov 28, 2026, in Central, with
// the boards' events, Casey's birthday and the boards' money.
import 'package:flutter/painting.dart' show ImageProvider;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/money/expense.dart';

export '../features/home/home_support.dart' show alex, jordan, riley, sam;

import '../features/events/events_support.dart';
import '../features/home/home_support.dart';
import '../features/money_tab/money_test_kit.dart' show HeldMoney, paidBy;
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import '../support/fake_auth.dart';
import '../support/fake_birthday_repository.dart';
import '../support/fake_chat_repository.dart';
import '../support/fake_chip_in_repository.dart';
import '../support/fake_member_actions.dart';
import '../support/fake_circles_repository.dart';
import '../support/fake_clock.dart';
import '../support/fake_inbox_repository.dart';
import '../support/fake_link_opener.dart';
import '../support/fake_pushes.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_event_photos.dart';
import '../support/fake_events_repository.dart';
import '../support/fake_groups_repository.dart';
import '../support/fake_nudge_voice_repository.dart';
import '../support/fake_online_status.dart';
import '../support/fake_photos.dart';
import '../support/fake_saved_groups_store.dart';
import '../support/fake_saved_plans_store.dart';
import '../support/fake_pass_split_repository.dart';
import '../support/fake_split_repository.dart';
import '../support/fake_time_zone.dart';
import '../support/fake_wishlist_repository.dart';
import '../support/fake_you_repository.dart';

final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// The ids of the boards' events, once added.
typedef BoardEvents = ({
  String friendsgiving,
  String pizza,
  String holiday,
  String swap,
});

/// Sam's world on the boards.
class BoardWorld {
  /// [me] signed in (Sam unless said), in The Usuals with all seven, Sam
  /// its owner; Casey's birthday on Tuesday, Dec 15. With [events], the
  /// boards' four events; with [money], the boards' balances; with
  /// [moreGroups], Sam also in Work Friends (Sam's) and Roommates (Alex's).
  BoardWorld({
    TestPerson? me,
    bool events = true,
    bool money = true,
    bool moreGroups = false,
    bool withCircles = false,
    this.squareMoney = false,
  }) : auth = FakeAuth.signedInAs(me ?? sam) {
    final world = groupOf(
      auth,
      testPeople,
      people: {
        ...fakePeople,
        casey.id: (firstName: casey.firstName, birthMonth: 12, birthDay: 15),
      },
    );
    crew = world.crew;
    groupId = world.groupId;
    this.events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: FakeTimeZone.central,
    );
    this.money = HeldMoney(me: () => auth.current?.id, now: clock.now);
    groups = FakeGroupsRepository(crew, caller: () => auth.current?.id);
    if (moreGroups) {
      workFriends = crew.addGroup(
        name: 'Work Friends',
        members: [sam.id, jordan.id, casey.id, morgan.id, taylor.id, riley.id],
      );
      roommates = crew.addGroup(
        name: 'Roommates',
        members: [alex.id, sam.id, riley.id],
      );
      _groupsNext();
    }
    if (events) ids = _boardEvents();
    if (withCircles) _circles();
    if (money) _boardMoney();
  }

  final FakeAuth auth;

  /// Whether every share of the boards' money is paid.
  final bool squareMoney;
  late final HomeCrew crew;
  late final String groupId;
  late final FakeEventsRepository events;
  late final HeldMoney money;
  late final FakeGroupsRepository groups;
  final clock = FakeClock(
    FakeTimeZone.central.momentAt(saturday, const ClockTime(12, 0)),
  );
  final online = FakeOnlineStatus();
  late final circles = FakeCirclesRepository(caller: () => auth.current?.id);
  final blocks = FakeBlocksRepository();
  final links = FakeLinkOpener();
  late final inbox = FakeInboxRepository(clock: clock);

  /// Your own profile: everyone as the boards' crew has them unless a
  /// shot puts its own in.
  FakeYouRepository? you;

  /// Birthday plans, notes and cards: none unless a shot puts its own in
  /// (bday-1).
  late final birthdays = FakeBirthdayRepository(
    caller: () => auth.current?.id,
    now: clock.now,
  );

  /// What each group has: a free group's limits unless a shot says
  /// otherwise (limits-1).
  final groupLimits = FakeGroupLimitsRepository();

  /// The groups' nudge voices: Standard unless a shot picks one (plus-2).
  final nudgeVoices = FakeNudgeVoiceRepository();

  /// Wishlists and their claims: none unless a shot puts its own in
  /// (bday-2).
  late final wishlists = FakeWishlistRepository(caller: () => auth.current?.id);

  /// Gift chip-ins: none unless a shot puts its own in (bday-3). Everyone
  /// is named as the crew has them; Jordan has the boards' pay links.
  late final chipIns = FakeChipInRepository(
    caller: () => auth.current?.id,
    now: clock.now,
    names: {for (final person in testPeople) person.id: person.firstName},
    payLinksOf: {jordan.id: jordanPayLinks},
  );

  /// The group's chats: the app's own empty ones unless a shot puts its
  /// own here before [pump].
  FakeChatRepository? chat;

  /// The events' photos and the groups' Rounds+ (photos-1). No group has
  /// ever had Rounds+ unless a shot says so (`photos.passes`), so the
  /// screens built before photos are drawn as a free group has them: no
  /// Photos page on an event that isn't over, no Album in Group settings.
  /// The photo screens' own shots give The Usuals Rounds+.
  final photos = FakeEventPhotos.free();

  /// Sam's split offers: none unless a shot puts one in (money-1).
  final splits = FakeSplitRepository();

  /// What Sam paid for The Usuals' Rounds+, and its split: nothing unless a
  /// shot puts it in (plus-3).
  late final passSplits = FakePassSplitRepository(
    caller: () => auth.current?.id,
  );
  String? climbers;
  final savedGroups = FakeSavedGroupsStore();
  final savedPlans = FakeSavedPlansStore();
  String? workFriends;
  String? roommates;
  BoardEvents? ids;

  /// Adds an event to The Usuals, made by [host] (Sam unless said), with
  /// each of [answers]. Returns its id.
  String add(
    String title,
    EventStart start, {
    String? place,
    TestPerson? host,
    Map<TestPerson, RsvpResponse> answers = const {},
    String? group,
    String? note,
    bool cancelled = false,
  }) {
    final id = events.addEvent(
      groupId: group ?? groupId,
      creatorId: (host ?? sam).id,
      title: title,
      start: start,
      placeName: place,
      note: note,
      cancelled: cancelled,
    );
    for (final MapEntry(key: person, value: answer) in answers.entries) {
      events.putAnswer(id, person.id, answer);
    }
    return id;
  }

  /// Friendsgiving today at 5 PM, Jordan hosting, all seven going; Pizza +
  /// Mario Kart on Thu, Dec 3, five going, Sam among them; the Holiday
  /// party on Dec 12, Morgan's, waiting on Sam; the swap on Dec 19, Sam
  /// a maybe.
  BoardEvents _boardEvents() => (
    friendsgiving: add(
      'Friendsgiving',
      central(saturday, 17),
      place: 'Jordan’s place',
      host: jordan,
      answers: {for (final p in testPeople) p: RsvpResponse.going},
    ),
    pizza: add(
      'Pizza + Mario Kart',
      central(december(3), 19),
      place: 'Sam’s',
      answers: {for (final p in testPeople.take(5)) p: RsvpResponse.going},
    ),
    holiday: add(
      'Holiday party',
      central(december(12), 20),
      place: 'Morgan’s',
      host: morgan,
      answers: {morgan: RsvpResponse.going, jordan: RsvpResponse.going},
    ),
    swap: add(
      'Secret Santa swap',
      central(december(19), 18),
      place: 'Riley’s',
      host: riley,
      answers: {sam: RsvpResponse.maybe, riley: RsvpResponse.going},
    ),
  );

  /// Climbers, Sam's, with Jordan, Alex and Riley, and Bouldering on Sat,
  /// Dec 5 at 10 AM, three going; Book club, Jordan's, with Sam and Casey.
  void _circles() {
    climbers = circles.addCircle(
      groupId: groupId,
      name: 'Climbers',
      creatorId: sam.id,
      memberIds: [jordan.id, alex.id, riley.id],
    );
    circles.addCircle(
      groupId: groupId,
      name: 'Book club',
      creatorId: jordan.id,
      memberIds: [sam.id, casey.id],
    );
    final bouldering = events.addEvent(
      groupId: groupId,
      creatorId: sam.id,
      title: 'Bouldering',
      start: central(december(5), 10),
      placeName: 'The Wall',
      circleId: climbers,
    );
    for (final person in [sam, jordan, alex]) {
      events.putAnswer(bouldering, person.id, RsvpResponse.going);
    }
  }

  /// The Events tab's two more: Trivia night on Dec 8, cancelled by Sam,
  /// and Jordan's Game night poll, three days to choose from, whose id it
  /// returns.
  String addTabExtras() {
    add('Trivia night', central(december(8), 19), cancelled: true);
    return events.addPoll(
      groupId: groupId,
      creatorId: jordan.id,
      title: 'Game night',
      days: [december(4), december(5), december(11)],
      time: const ClockTime(19, 0),
      dayZone: FakeTimeZone.central,
    );
  }

  /// The selector's rows: The Usuals next has Friendsgiving today; Work
  /// Friends has Trivia night on Thursday, waiting on Sam; Roommates has
  /// nothing planned.
  void _groupsNext() {
    GroupSummary next(GroupSummary row, String title, DateTime at, int wait) =>
        GroupSummary(
          groupId: row.groupId,
          name: row.name,
          role: row.role,
          muted: row.muted,
          nudgesOff: row.nudgesOff,
          joinedAt: row.joinedAt,
          memberCount: row.memberCount,
          ownerName: row.ownerName,
          waitingCount: wait,
          nextEventId: 'next-${row.groupId}',
          nextEventTitle: title,
          nextEventStartsAt: at.toUtc(),
        );
    final friendsgiving = FakeTimeZone.central.momentAt(
      saturday,
      const ClockTime(17, 0),
    );
    final trivia = FakeTimeZone.central.momentAt(
      december(3),
      const ClockTime(19, 0),
    );
    groups.extras[groupId] = (row) =>
        next(row, 'Friendsgiving', friendsgiving, 0);
    groups.extras[workFriends!] = (row) => next(row, 'Trivia night', trivia, 1);
  }

  /// The boards' money: Sam owes Jordan $18 of the $108 Cabin weekend;
  /// Alex owes Sam $12 of the $48 Pizza night, which Riley and Casey have
  /// paid; Sam has paid a share of Jordan's $96 Friendsgiving groceries and
  /// had all of the $64 Bonfire night s'mores paid back.
  void _boardMoney() {
    final now = clock.now().toUtc();
    Expense cost(
      String id,
      String title,
      String note,
      TestPerson payer,
      int cents,
      List<TestPerson> people,
      int daysAgo, {
      List<TestPerson> paid = const [],
    }) {
      var made = money.split(
        id: id,
        eventId: id == 'groceries' && ids != null ? ids!.friendsgiving : id,
        eventTitle: title,
        payerId: payer.id,
        amountCents: cents,
        note: note,
        people: [for (final p in people) p.id],
        createdAt: now.subtract(Duration(days: daysAgo)),
      );
      for (final person in squareMoney ? people : paid) {
        made = paidBy(made, person.id);
      }
      money.put(made);
      return made;
    }

    final six = testPeople.take(6).toList();
    cost(
      'groceries',
      'Friendsgiving',
      'Groceries',
      jordan,
      9600,
      six,
      0,
      paid: [sam],
    );
    cost(
      'pizza',
      'Pizza night',
      'Pizza',
      sam,
      4800,
      [sam, alex, riley, casey],
      2,
      paid: [riley, casey],
    );
    cost('cabin', 'Cabin weekend', 'Cabin + groceries', jordan, 10800, six, 1);
    cost(
      'smores',
      'Bonfire night',
      'S’mores + firewood',
      sam,
      6400,
      testPeople.take(4).toList(),
      40,
      paid: [jordan, alex, riley],
    );
  }

  /// Pumps the app on Home, settled unless [settle] is false, with the
  /// phone's pushes as [pushes] says, at [textScale] times the text size,
  /// on [phone] (the boards' 390x844 unless said). Photos are drawn as
  /// [photoImages] makes them and picked from [photoPicker], when given.
  Future<void> pump(
    WidgetTester tester, {
    bool settle = true,
    bool withGroups = false,
    PushPermissionState? pushes,
    double textScale = 1,
    Phone phone = everydayPhone,
    ImageProvider Function(Uri link)? photoImages,
    FakePhotoPicker? photoPicker,
    List<Override> overrides = const [],
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    money: money,
    clock: clock,
    timeZone: FakeTimeZone.central,
    online: online,
    savedPlans: savedPlans,
    groups: withGroups ? groups : null,
    circles: circles,
    blocks: blocks,
    links: links,
    inbox: inbox,
    splits: splits,
    passSplits: passSplits,
    eventPhotos: photos,
    photoImages: photoImages,
    photoPicker: photoPicker,
    birthdays: birthdays,
    wishlists: wishlists,
    groupLimits: groupLimits,
    nudgeVoices: nudgeVoices,
    chipIns: chipIns,
    you: you,
    savedGroups: withGroups ? savedGroups : null,
    pushPermission: pushes == null ? null : FakePushPermission(state: pushes),
    textScale: textScale,
    settle: settle,
    phone: phone,
    chat: chat,
    overrides: overrides,
  );
}
