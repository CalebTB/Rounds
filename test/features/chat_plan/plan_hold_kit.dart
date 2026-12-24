// Chat piece 4, Part B: Friendsgiving's chat with plans to make from its
// messages, on fakes: the bring list, the plan server functions writing
// their grey lines, a cost, and events made from messages.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_plan/chat_plan_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money/money_providers.dart';

import '../../support/fake_bring_repository.dart';
import '../../support/fake_chat_plan_repository.dart';
import '../chat/chat_test_kit.dart';

export '../chat/chat_test_kit.dart';

/// The messages the boards make plans from.
const chips = 'I’ll bring chips';
const snacks = 'Turkey’s handled. Who’s doing snacks?';
const leftovers = 'Leftovers lunch Sunday at 1?';
const ice = 'Can someone grab ice?';
const paid = 'I paid \$40 for ice and drinks';
const gameNight = 'Game night, Fri or Sat?';

/// Friendsgiving's chat, its bring list on, as [me] (Sam unless said)
/// reads it, with the plan server functions and the bring list on fakes.
class PlanWorld {
  PlanWorld({
    TestPerson? me,
    bool bringListOn = true,
    bool cancelled = false,
    List<TestPerson>? members,
  }) : world = ChatWorld(me ?? sam, members: members) {
    eventId = world.events.addEvent(
      id: 'friendsgiving',
      groupId: world.groupId,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: StartsAt(central(11, 28, 17)),
      bringListOn: bringListOn,
      cancelled: cancelled,
      dayZone: zone,
    );
    bring = FakeBringRepository(
      caller: () => world.auth.current!.id,
      eventId: eventId,
      groupId: world.groupId,
      hostId: jordan.id,
    );
    plan = FakeChatPlanRepository(
      chat: world.chat,
      caller: () => world.auth.current?.id,
      now: () => world.clock.now().toUtc(),
      bring: bring,
    );
    world.overrides = [
      bringRepositoryProvider.overrideWithValue(bring),
      chatPlanRepositoryProvider.overrideWithValue(plan),
      expenseProvider.overrideWith((ref, id) async {
        final cost = costs[id];
        if (cost == null) throw const MoneyFailure(MoneyFailureKind.notFound);
        return cost;
      }),
    ];
  }

  final ChatWorld world;
  late final String eventId;
  late final FakeBringRepository bring;
  late final FakeChatPlanRepository plan;

  /// The costs the lines may name, by id.
  final costs = <String, Expense>{};

  /// [author]'s message at [at] today, Nov 28.
  ChatMessage say(TestPerson author, String body, int hour, int minute) =>
      world.say(eventId, author, body, central(11, 28, hour, minute));

  /// The grey line under [source] for [made] by [actor], as the server
  /// writes it.
  ChatMessage line(
    ChatMessage source,
    ChatMade made,
    String madeId,
    TestPerson actor, {
    required int hour,
    required int minute,
  }) => world.chat.addMessage(
    ChatMessage.fromRow({
      'id': 'line-${source.id}',
      ...source.room.toRow(),
      'user_id': null,
      'kind': 'system',
      'body': '',
      'client_id': null,
      'reply_to_id': null,
      'data': {
        'line': made.lineName,
        'actor_id': actor.id,
        'actor_name': actor.firstName,
        'source_id': source.id,
        'made_id': madeId,
      },
      'created_at': central(11, 28, hour, minute).toUtc().toIso8601String(),
    }),
  );

  /// A cost [payer] paid, shared by [count] people.
  Expense cost(
    String id,
    TestPerson payer,
    int cents,
    String note, {
    int count = 8,
  }) {
    final expense = Expense(
      id: id,
      eventId: eventId,
      eventTitle: 'Friendsgiving',
      payerId: payer.id,
      amountCents: cents,
      note: note,
      createdAt: central(11, 28, 11).toUtc(),
      shares: [
        for (var i = 0; i < count; i++)
          ExpenseShare(
            personId: 'person-$i',
            amountCents: cents ~/ count,
            paidAt: null,
            markedBy: null,
          ),
      ],
    );
    costs[id] = expense;
    return expense;
  }

  /// The room the chat is.
  ChatRoom get room => ChatRoom.event(eventId);
}
