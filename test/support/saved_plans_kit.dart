// Home's saved plans for the tests: a group, an event, a date poll and a
// money overview, built by hand so a test says only what it changes.
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/event_summary.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/saved/saved_plans.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/poll/poll_detail.dart';
import 'package:rounds/features/poll/poll_option.dart';

/// A group of [memberIds], the first its owner.
CrewGroup savedGroup({
  String id = 'g1',
  String name = 'The Usuals',
  List<String> memberIds = const ['p1', 'p2'],
  List<String>? names,
}) => CrewGroup(
  id: id,
  name: name,
  ownerId: memberIds.first,
  photoPath: 'groups/$id.jpg',
  members: [
    for (final (i, memberId) in memberIds.indexed)
      CrewMember(
        id: memberId,
        firstName: names?[i] ?? 'Friend $i',
        birthMonth: 3 + i,
        birthDay: 10 + i,
        role: i == 0 ? CrewRole.owner : CrewRole.member,
        joinedAt: DateTime.utc(2026, 1, 1 + i, 9),
        joinOrder: i + 1,
      ),
  ],
);

/// A scheduled event starting at [startsAt], with [creatorId] going.
EventSummary savedEvent({
  String id = 'e1',
  String groupId = 'g1',
  String title = 'Friendsgiving',
  String creatorId = 'p1',
  required DateTime startsAt,
  String? placeName = 'Jordan’s place',
}) => EventSummary(
  event: Event(
    id: id,
    groupId: groupId,
    creatorId: creatorId,
    title: title,
    start: StartsAt(startsAt),
    endsAt: startsAt.toUtc().add(const Duration(hours: 4)),
    secretSanta: false,
    createdAt: DateTime.utc(2026, 11, 1, 8),
    placeName: placeName,
    note: 'Bring a dish',
    repeat: EventRepeat.yearly,
    timeZone: 'America/Chicago',
  ),
  myAnswer: RsvpResponse.going,
  goingCount: 1,
  maybeCount: 0,
  noCount: 0,
  goingIds: [creatorId],
  guests: {creatorId: 1},
);

/// A date poll still picking between a day and a time, with one vote.
EventSummary savedPoll({String groupId = 'g1', String voterId = 'p2'}) =>
    EventSummary(
      event: Event(
        id: 'poll-1',
        groupId: groupId,
        creatorId: voterId,
        title: 'Game night',
        start: null,
        endsAt: null,
        secretSanta: false,
        createdAt: DateTime.utc(2026, 11, 2, 8),
        status: EventStatus.polling,
      ),
      myAnswer: null,
      goingCount: 0,
      maybeCount: 0,
      noCount: 0,
      goingIds: const [],
      poll: PollDetail(
        options: [
          const PollOption(id: 'o1', start: StartsOn(CalendarDay(2026, 12, 5))),
          PollOption(id: 'o2', start: StartsAt(DateTime.utc(2026, 12, 6, 1))),
        ],
        votes: {
          'o1': {voterId: true},
          'o2': {voterId: false},
        },
        votedAt: {voterId: DateTime.utc(2026, 11, 3, 10)},
      ),
      answeredPoll: false,
    );

/// [personId] owes [otherId] $18 for Cabin weekend.
MoneyOverview savedMoney({
  String personId = 'p1',
  String otherId = 'p2',
  String otherName = 'Friend 1',
}) => MoneyOverview(
  balances: [
    Balance(
      personId: otherId,
      name: otherName,
      youOweCents: 1800,
      owedToYouCents: 0,
      nudgedAt: DateTime.utc(2026, 11, 20, 9),
    ),
  ],
  activity: [
    ActivityItem(
      expenseId: 'x1',
      eventId: 'e0',
      eventTitle: 'Cabin weekend',
      payerId: otherId,
      payerName: otherName,
      amountCents: 3600,
      note: 'Groceries',
      createdAt: DateTime.utc(2026, 11, 10, 9),
      peopleCount: 2,
      myShareCents: 1800,
      myPaidAt: null,
      owedToMeCents: 0,
      unpaidPersonIds: [personId],
    ),
  ],
);

SavedPlans savedPlans({
  String personId = 'p1',
  String groupId = 'g1',
  CrewGroup? group,
  bool hasAnyEvent = true,
  List<EventSummary>? upcoming,
  MoneyOverview? money,
  DateTime? savedAt,
}) => SavedPlans(
  personId: personId,
  groupId: groupId,
  group: group ?? savedGroup(id: groupId, memberIds: [personId, 'p2']),
  hasAnyEvent: hasAnyEvent,
  upcoming:
      upcoming ??
      [
        savedEvent(groupId: groupId, startsAt: DateTime.utc(2026, 11, 28, 23)),
        savedPoll(groupId: groupId),
      ],
  money: money,
  savedAt: savedAt ?? DateTime.utc(2026, 11, 28, 22, 12),
);
