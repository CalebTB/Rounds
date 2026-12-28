import 'dart:async';

import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/config/group_limits_repository.dart';

/// How long an event's chat is kept with Rounds+ (photos-2): 30 days,
/// saying so 3 days before the last.
const fakeEventChatMonth = EventChatMonth(keepDays: 30, warnDays: 3);

/// What `group_limits` answers for a group without Rounds+ that never had
/// it: the numbers `app_config` has, and a crew chat cleared after a year.
const fakeFreeGroupLimits = GroupLimits(
  hasPlus: false,
  anyEmoji: false,
  wishLinksMaxCount: 10,
  pollChoicesMaxCount: 6,
  pollMaxDays: 5,
  crewChat: CrewChatKeep(keepDays: 365),
  eventChat: EventChatKeep(keepDays: 7),
);

/// What `group_limits` answers for a group with Rounds+ (limits-1): any
/// emoji, 30 links, 12 choices, 10 days, and a crew chat that is kept.
const fakePlusGroupLimits = GroupLimits(
  hasPlus: true,
  anyEmoji: true,
  wishLinksMaxCount: 30,
  pollChoicesMaxCount: 12,
  pollMaxDays: 10,
  crewChat: CrewChatKeep(),
  eventChat: EventChatKeep(keepDays: 7, month: fakeEventChatMonth),
);

/// What `group_limits` answers for a group whose Rounds+ ended: the free
/// numbers again, and its crew messages sent at or before [lockedBefore]
/// locked until [clearsAt], when they are deleted. The chats of events over
/// by [endedAt] keep their month; without it none does.
GroupLimits fakeLapsedGroupLimits({
  required DateTime lockedBefore,
  required DateTime clearsAt,
  DateTime? endedAt,
}) => GroupLimits(
  hasPlus: false,
  anyEmoji: false,
  wishLinksMaxCount: 10,
  pollChoicesMaxCount: 6,
  pollMaxDays: 5,
  crewChat: CrewChatKeep(
    keepDays: 365,
    lockedBefore: lockedBefore.toUtc(),
    clearsAt: clearsAt.toUtc(),
  ),
  eventChat: EventChatKeep(
    keepDays: 7,
    month: endedAt == null
        ? null
        : EventChatMonth(
            keepDays: fakeEventChatMonth.keepDays,
            warnDays: fakeEventChatMonth.warnDays,
            endedBy: endedAt.toUtc(),
          ),
  ),
);

/// The groups' limits in memory, as the server gives them: [limits] for
/// every group but those in [byGroup]. A free group unless a test says
/// otherwise, so every screen looks as it does without Rounds+.
///
/// It records every read in [reads]. With [error] set a read fails; while
/// [hold] is set it waits on it. [passChanges] fires when it is listened
/// to, as the real one does on joining (not with [joins] false), and each
/// time a test calls [passChanged] or [change].
class FakeGroupLimitsRepository implements GroupLimitsRepository {
  FakeGroupLimitsRepository({this.limits = fakeFreeGroupLimits});

  GroupLimits limits;
  final byGroup = <String, GroupLimits>{};
  Object? error;
  Completer<void>? hold;
  bool joins = true;

  /// The group of every read, in order.
  final reads = <String>[];

  /// How many listen to [passChanges] now.
  int listening = 0;

  final _changes = StreamController<void>.broadcast();

  @override
  Future<GroupLimits> read(String groupId) async {
    reads.add(groupId);
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return byGroup[groupId] ?? limits;
  }

  @override
  Stream<void> passChanges() {
    late final StreamController<void> heard;
    StreamSubscription<void>? changes;
    heard = StreamController<void>(
      onListen: () {
        listening++;
        changes = _changes.stream.listen(heard.add);
        if (joins) heard.add(null);
      },
      onCancel: () async {
        listening--;
        await changes?.cancel();
      },
    );
    return heard.stream;
  }

  /// A pass changed on the server: every listener hears it.
  void passChanged() => _changes.add(null);

  /// [groupId] has [now] from here on, and its listeners hear a pass
  /// change, as after a purchase, a refund or the test switch.
  void change(String groupId, GroupLimits now) {
    byGroup[groupId] = now;
    passChanged();
  }
}
