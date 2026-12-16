// Chat piece 4, Part C's test kit: a chat message's Split it, Make an event
// and Start a date poll started straight from their starters, on the
// boards' world, with the lines they ask for kept.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/chat_plan_repository.dart';
import 'package:rounds/features/chat_plan/made_marker.dart';
import 'package:rounds/features/chat_plan/plan_reader.dart';
import 'package:rounds/features/chat_plan/plan_source.dart';
import 'package:rounds/features/chat_plan/plan_start.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_polls_repository.dart';
import '../../support/fake_time_zone.dart';

/// `mark_made_from_message` and `mark_made_in_crew_chat` as lists: each
/// call kept, the line's id given back, or [failures] thrown first, one a
/// call.
class MarkedLines implements ChatPlanRepository {
  final marks = <({String messageId, ChatMade made, String madeId})>[];

  /// Thrown by the next calls, in order, before any goes through.
  final failures = <ChatPlanProblem>[];

  @override
  Future<String> markMadeFromMessage({
    required String messageId,
    required ChatMade made,
    required String madeId,
  }) async {
    if (failures.isNotEmpty) {
      throw ChatPlanFailure(failures.removeAt(0));
    }
    marks.add((messageId: messageId, made: made, madeId: madeId));
    return 'line-${marks.length}';
  }

  /// `mark_made_in_crew_chat`'s calls, from the crew chat's +.
  final crewMarks = <({String groupId, ChatMade made, String madeId})>[];

  @override
  Future<String> markMadeInCrewChat({
    required String groupId,
    required ChatMade made,
    required String madeId,
  }) async {
    if (failures.isNotEmpty) {
      throw ChatPlanFailure(failures.removeAt(0));
    }
    crewMarks.add((groupId: groupId, made: made, madeId: madeId));
    return 'crew-line-${crewMarks.length}';
  }

  @override
  Future<String> bringFromMessage({
    required String messageId,
    required String label,
    required bool bringIt,
  }) => throw UnimplementedError('Part B');
}

/// A marker over [lines] that never waits to try again.
MadeMarker markerOver(MarkedLines lines) =>
    MadeMarker(lines, retryAfter: const [Duration.zero, Duration.zero]);

/// [text] sent in [room] by [author] (Sam unless said), as Sam holds it.
PlanSource messageIn(ChatRoom room, String text, {TestPerson? author}) {
  final from = author ?? sam;
  return PlanSource(
    messageId: 'message-1',
    room: room,
    authorId: from.id,
    text: text,
    authorName: from.id == sam.id ? null : from.firstName,
  );
}

/// A form a starter opened; [made] is set once it closes.
class Started {
  /// True when something was made, false when it opened nothing or was
  /// backed out of; null while the form is open.
  bool? made;
}

/// Starts [start] for [source] over the app's tabs, read on [world]'s clock
/// in Central, as the hold menu does, and settles.
Future<Started> startOn(
  WidgetTester tester,
  BoardWorld world,
  PlanStart start,
  PlanSource source,
) async {
  final reading = PlanReader.read(
    source.text,
    world.clock.now(),
    FakeTimeZone.central,
  );
  final started = Started();
  unawaited(
    start
        .start(tester.element(find.byType(AppTabBar)), source, reading)
        .then((made) => started.made = made),
  );
  await tester.pumpAndSettle();
  return started;
}

/// Pumps [world] on Home, with [polls] for Find a date's sends, on
/// [phone] at [textScale].
Future<void> pumpWorld(
  WidgetTester tester,
  BoardWorld world, {
  FakePollsRepository? polls,
  Phone phone = everydayPhone,
  double textScale = 1,
}) => pumpApp(
  tester,
  auth: world.auth,
  crew: world.crew,
  events: world.events,
  money: world.money,
  clock: world.clock,
  timeZone: FakeTimeZone.central,
  circles: world.circles,
  splits: world.splits,
  polls: polls,
  phone: phone,
  textScale: textScale,
);
