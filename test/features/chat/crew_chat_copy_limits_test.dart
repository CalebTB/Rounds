// The phone's copy of a crew chat goes by its group's limits (limits-1,
// Part G): a group with Rounds+ keeps every message, so its copy gets a
// clearing moment a year from now instead of none, which start-up would
// drop it for; a group whose Rounds+ ended has its locked messages left
// out of the copy; and the copy is written again when the limits change.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/features/chat/chat_body.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';

import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_limits_repository.dart';
import 'chat_test_kit.dart';
import 'crew_chat_kit.dart';

const year = Duration(days: fakeCrewChatKeepDays);

void main() {
  testWidgets('a group without Rounds+ keeps its copy the group\'s keep '
      'days past the newest message', (tester) async {
    final world = ChatWorld(sam);
    world.groupLimits.byGroup[world.groupId] = const GroupLimits(
      hasPlus: false,
      anyEmoji: false,
      wishLinksMaxCount: 10,
      pollChoicesMaxCount: 6,
      pollMaxDays: 5,
      crewChat: CrewChatKeep(keepDays: 30),
      eventChat: EventChatKeep(keepDays: 7),
    );
    final sent = noonInCentral.subtract(const Duration(days: 3));
    world.sayInCrew(alex, 'Who is around Saturday?', sent);
    await world.openCrewChat(tester);

    final copy = world.copies.of(sam.id, world.crewChatKey)!;
    expect(copy.clearsAt, sent.toUtc().add(const Duration(days: 30)));
    expect(world.groupLimits.reads, contains(world.groupId));
  });

  testWidgets('a group with Rounds+ keeps every message, and its copy '
      'stays a year from now however old its newest message is, so '
      'start-up doesn\'t drop it', (tester) async {
    final world = ChatWorld(sam);
    world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    world.sayInCrew(
      alex,
      'Who is around Saturday?',
      noonInCentral.subtract(const Duration(days: 500)),
    );
    await world.openCrewChat(tester);

    final copy = world.copies.of(sam.id, world.crewChatKey);
    expect(copy, isNotNull);
    expect(copy!.messages, hasLength(1));
    expect(copy.clearsAt, noonInCentral.toUtc().add(year));

    await world.copies.dropCleared(
      noonInCentral.add(year - const Duration(days: 1)),
    );
    expect(world.copies.of(sam.id, world.crewChatKey), isNotNull);
  });

  testWidgets('a group whose Rounds+ ended has its locked messages left '
      'out of the copy', (tester) async {
    final world = ChatWorld(sam);
    final lock = noonInCentral.subtract(const Duration(days: 365));
    world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
      lockedBefore: lock,
      clearsAt: noonInCentral.add(const Duration(days: 60)),
    );
    world
      ..sayInCrew(alex, 'Two summers ago.', lock, id: 'locked')
      ..sayInCrew(
        jordan,
        'Just inside the year.',
        lock.add(const Duration(minutes: 1)),
        id: 'open',
      );
    await world.openCrewChat(tester);

    final copy = world.copies.of(sam.id, world.crewChatKey)!;
    expect([for (final message in copy.messages) message.id], ['open']);
    expect(
      copy.clearsAt,
      lock.add(const Duration(minutes: 1)).toUtc().add(year),
    );
  });

  testWidgets('when Rounds+ starts or ends while the chat is open, the '
      'copy is written again to match', (tester) async {
    final world = ChatWorld(sam);
    final old = noonInCentral.subtract(const Duration(days: 20));
    final recent = noonInCentral.subtract(const Duration(days: 2));
    world
      ..sayInCrew(alex, 'Who is around Saturday?', old, id: 'old')
      ..sayInCrew(jordan, 'Me.', recent, id: 'recent');
    await world.openCrewChat(tester);
    ChatThreadCopy copy() => world.copies.of(sam.id, world.crewChatKey)!;
    List<String> kept() => [for (final message in copy().messages) message.id];
    expect(kept(), ['old', 'recent']);
    expect(copy().clearsAt, recent.toUtc().add(year));

    // The group gets Rounds+: every message kept.
    world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(kept(), ['old', 'recent']);
    expect(copy().clearsAt, noonInCentral.toUtc().add(year));

    // It ends: what was sent at or before the lock leaves the copy.
    world.groupLimits.change(
      world.groupId,
      fakeLapsedGroupLimits(
        lockedBefore: old,
        clearsAt: noonInCentral.add(const Duration(days: 60)),
      ),
    );
    await tester.pumpAndSettle();
    expect(kept(), ['recent']);
    expect(copy().clearsAt, recent.toUtc().add(year));
  });

  testWidgets('with the group\'s limits out of reach the copy goes by the '
      'year in app_config, as before', (tester) async {
    final world = ChatWorld(sam);
    world.groupLimits.error = Exception('offline');
    world.sayInCrew(alex, 'Who is around Saturday?', noonInCentral);
    await world.openCrewChat(tester);

    final copy = world.copies.of(sam.id, world.crewChatKey)!;
    expect(copy.clearsAt, noonInCentral.toUtc().add(year));
  });

  testWidgets('an event\'s chat asks for its group\'s limits, which say how '
      'long it is kept (photos-2), and stops hearing pass changes once it is '
      'closed', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open.', central(11, 28, 11));
    await world.open(tester, id);

    expect(world.groupLimits.reads.toSet(), {world.groupId});
    expect(world.groupLimits.listening, 1);

    // Reading the chat again, and writing its copy, asks nothing more.
    final asked = world.groupLimits.reads.length;
    world.say(id, alex, 'On my way.', central(11, 28, 11, 30));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(inChat(find.text('On my way.')), findsOneWidget);
    expect(world.groupLimits.reads, hasLength(asked));

    GoRouter.of(tester.element(find.byType(ChatBody))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ChatBody), findsNothing);
    expect(world.groupLimits.listening, 0);
  });

  testWidgets('a one-off\'s chat never asks for a group\'s limits', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.events.addEvent(
      groupId: null,
      creatorId: sam.id,
      title: 'Coffee',
      start: StartsAt(central(11, 28, 17)),
    );
    await world.open(tester, id);

    expect(world.groupLimits.reads, isEmpty);
    expect(world.groupLimits.listening, 0);
  });

  testWidgets('the crew chat stops hearing pass changes once it is closed', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    world.sayInCrew(alex, 'Who is around Saturday?', noonInCentral);
    await world.openCrewChat(tester);
    expect(world.groupLimits.listening, 1);

    GoRouter.of(tester.element(find.byType(ChatBody))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ChatBody), findsNothing);
    expect(world.groupLimits.listening, 0);
  });
}
