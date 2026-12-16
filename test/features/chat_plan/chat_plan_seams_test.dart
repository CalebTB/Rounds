// Chat pieces 4 to 6, Part G: the seams the other parts plug into. The
// grey line's shape as Part A writes it, the thread placing it under its
// message, the agreed names and their stand-ins, and the fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_rows.dart';
import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/plan_starter.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/fake_chat_cards_repository.dart';
import '../../support/fake_chat_plan_repository.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_time_zone.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

Map<String, dynamic> lineRow({
  String id = 'l1',
  String line = 'event_made',
  String? sourceId = 'm1',
  String createdAt = '2026-12-16T18:10:00Z',
}) => {
  'id': id,
  'event_id': 'e1',
  'user_id': null,
  'kind': 'system',
  'body': '',
  'client_id': null,
  'reply_to_id': null,
  'data': {
    'line': line,
    'actor_id': sam.id,
    'actor_name': 'Sam',
    'source_id': ?sourceId,
    'made_id': 'made-1',
  },
  'created_at': createdAt,
};

ChatMessage text(String id, String author, String at) => ChatMessage(
  id: id,
  room: const ChatRoom.event('e1'),
  kind: ChatMessageKind.text,
  authorId: author,
  body: 'Leftovers lunch Sunday at 1?',
  sentAt: DateTime.parse(at),
);

List<ChatRow> rowsOf(List<ChatMessage> messages, {String? firstUnreadId}) =>
    chatRows(
      messages: messages,
      reported: const {},
      firstUnreadId: firstUnreadId,
      waiting: const [],
      sending: const {},
      viewerId: sam.id,
      zone: FakeTimeZone.central,
    );

void main() {
  group('the grey line for a plan made from a message', () {
    test('reads each kind, with ids only, and keeps them in the copy', () {
      for (final made in ChatMade.values) {
        final message = ChatMessage.fromRow(lineRow(line: made.lineName));
        expect(
          message.line,
          ChatLineMade(
            actorId: sam.id,
            actorName: 'Sam',
            made: made,
            sourceId: 'm1',
            madeId: 'made-1',
          ),
        );
        expect(ChatMessage.fromRow(message.toRow()), message);
      }
    });

    test(
      'mark_made_from_message takes cost, event and poll; bring has none',
      () {
        expect(ChatMade.cost.madeKind, 'cost');
        expect(ChatMade.event.madeKind, 'event');
        expect(ChatMade.poll.madeKind, 'poll');
        expect(ChatMade.bring.madeKind, isNull);
      },
    );

    test('one made from the crew chat\'s +, with no message, reads with no '
        'source, keeps it so in the copy, and sits at its own time '
        '(Caleb, Dec 16)', () {
      final row = lineRow(sourceId: null)
        ..remove('event_id')
        ..['group_id'] = 'g1';
      final message = ChatMessage.fromRow(row);
      expect(message.room, const ChatRoom.group('g1'));
      expect(
        message.line,
        ChatLineMade(
          actorId: sam.id,
          actorName: 'Sam',
          made: ChatMade.event,
          sourceId: null,
          madeId: 'made-1',
        ),
      );
      expect(message.toRow()['data'], isNot(contains('source_id')));
      expect(ChatMessage.fromRow(message.toRow()), message);

      final before = text('m2', jordan.id, '2026-12-16T18:05:00Z');
      final after = text('m3', jordan.id, '2026-12-16T18:20:00Z');
      final keys = [
        for (final row in rowsOf([before, message, after])) row.key,
      ];
      expect(keys, ['day 2026-12-16', 'text m2', 'made l1', 'text m3']);
    });

    test('sits right under its message, with messages in between', () {
      final source = text('m1', jordan.id, '2026-12-16T18:00:00Z');
      final reply = text('m2', jordan.id, '2026-12-16T18:05:00Z');
      final line = ChatMessage.fromRow(lineRow());
      final rows = rowsOf([source, reply, line]);
      final keys = [for (final row in rows) row.key];
      expect(keys, ['day 2026-12-16', 'text m1', 'made l1', 'text m2']);
      expect((rows[2] as ChatMadeRow).line.madeId, 'made-1');
    });

    test('with its message gone, sits where its own time puts it', () {
      final reply = text('m2', jordan.id, '2026-12-16T18:05:00Z');
      final line = ChatMessage.fromRow(lineRow());
      final keys = [
        for (final row in rowsOf([reply, line])) row.key,
      ];
      expect(keys, ['day 2026-12-16', 'text m2', 'made l1']);
    });

    test('the New line goes above it when it is the first unread', () {
      final source = text('m1', jordan.id, '2026-12-16T18:00:00Z');
      final reply = text('m2', jordan.id, '2026-12-16T18:05:00Z');
      final line = ChatMessage.fromRow(lineRow());
      final keys = [
        for (final row in rowsOf([source, reply, line], firstUnreadId: 'l1'))
          row.key,
      ];
      expect(keys, ['day 2026-12-16', 'text m1', 'new', 'made l1', 'text m2']);
    });
  });

  group('the plan starters', () {
    test('all four actions are ready once Parts B and C are joined', () {
      for (final action in PlanAction.values) {
        expect(PlanStarter.ready(action), isTrue, reason: action.name);
      }
    });

    test('a source names its sender unless it is your own', () {
      final message = text('m1', jordan.id, '2026-12-16T18:00:00Z');
      final theirs = PlanSource.of(
        message,
        viewerId: sam.id,
        authorName: 'Jordan',
      );
      expect(theirs.own, isFalse);
      expect(theirs.authorName, 'Jordan');
      final mine = PlanSource.of(
        message,
        viewerId: jordan.id,
        authorName: 'Jordan',
      );
      expect(mine.own, isTrue);
      expect(mine.text, 'Leftovers lunch Sunday at 1?');
      expect(mine.room, const ChatRoom.event('e1'));
    });
  });

  group('the server calls, on fakes', () {
    late FakeChatRepository chat;
    late FakeChatPlanRepository plan;
    var caller = sam.id;
    final now = DateTime.utc(2026, 12, 16, 18, 10);

    setUp(() {
      caller = sam.id;
      chat = FakeChatRepository(caller: () => caller, now: () => now);
      plan = FakeChatPlanRepository(
        chat: chat,
        caller: () => caller,
        now: () => now,
      );
    });

    test('Add to bring list writes the line under the message', () async {
      final source = chat.addText(
        'e1',
        authorId: sam.id,
        body: "I'll bring chips",
        sentAt: DateTime.utc(2026, 12, 16, 18),
      );
      final itemId = await plan.bringFromMessage(
        messageId: source.id,
        label: 'Chips',
        bringIt: true,
      );
      final line = plan.lines.single.line! as ChatLineMade;
      expect(line.made, ChatMade.bring);
      expect(line.madeId, itemId);
      expect(line.sourceId, source.id);
      expect(line.actorName, 'Sam');
      final rows = rowsOf(chat.messagesIn('e1'));
      expect(rows.last, isA<ChatMadeRow>());
    });

    test('Split it only on your own message, and only once', () async {
      final theirs = chat.addText('e1', authorId: jordan.id, body: '\$40');
      await expectLater(
        plan.markMadeFromMessage(
          messageId: theirs.id,
          made: ChatMade.cost,
          madeId: 'cost-1',
        ),
        throwsA(
          isA<ChatPlanFailure>().having(
            (f) => f.problem,
            'problem',
            ChatPlanProblem.notYourMessage,
          ),
        ),
      );
      final mine = chat.addText('e1', authorId: sam.id, body: '\$40');
      await plan.markMadeFromMessage(
        messageId: mine.id,
        made: ChatMade.cost,
        madeId: 'cost-1',
      );
      await expectLater(
        plan.markMadeFromMessage(
          messageId: mine.id,
          made: ChatMade.cost,
          madeId: 'cost-1',
        ),
        throwsA(
          isA<ChatPlanFailure>().having(
            (f) => f.problem,
            'problem',
            ChatPlanProblem.alreadyMarked,
          ),
        ),
      );
    });

    test('the server\'s codes read as their problems', () {
      expect(chatPlanProblemForCode('RD072'), ChatPlanProblem.messageNotFound);
      expect(chatPlanProblemForCode('RD073'), ChatPlanProblem.notAMessage);
      expect(chatPlanProblemForCode('RD074'), ChatPlanProblem.noEventHere);
      expect(chatPlanProblemForCode('RD075'), ChatPlanProblem.notYourMessage);
      expect(chatPlanProblemForCode('RD076'), ChatPlanProblem.madeNotFound);
      expect(chatPlanProblemForCode('RD077'), ChatPlanProblem.alreadyMarked);
      expect(chatPlanProblemForCode('42501'), ChatPlanProblem.messageNotFound);
      expect(chatPlanProblemForCode(null), ChatPlanProblem.unreachable);
    });
  });

  group('the card read', () {
    Map<String, dynamic> cardRow({String state = 'polling'}) => {
      'event_id': 'e2',
      'host_id': sam.id,
      'title': 'Game night',
      'state': state,
      'starts_at': state == 'open' ? '2026-12-19T01:00:00+00:00' : null,
      'starts_on': null,
      'place_name': null,
      'address': null,
      'going': 4,
      'maybe': 1,
      'no': 0,
      'going_faces': [sam.id, jordan.id],
      'maybe_faces': <String>[],
      'no_faces': <String>[],
      'my_answer': 'going',
      'answered': 6,
      'asked': 9,
      'days': state == 'polling'
          ? [
              {
                'option_id': 'o1',
                'starts_at': '2026-12-19T01:00:00+00:00',
                'starts_on': null,
                'can': 4,
                'mine': true,
              },
            ]
          : null,
    };

    test('reads chat_card_events\' row as Part G\'s note agrees', () {
      final poll = ChatCardEvent.fromRow(cardRow());
      expect(poll.state, ChatCardState.polling);
      expect(poll.start, isNull);
      expect(poll.counts[RsvpResponse.going], 4);
      expect(poll.faces[RsvpResponse.going], [sam.id, jordan.id]);
      expect(poll.myAnswer, RsvpResponse.going);
      expect(poll.days!.single.can, 4);
      expect(poll.days!.single.mine, isTrue);
      expect(poll.hostId, sam.id);
      final event = ChatCardEvent.fromRow(cardRow(state: 'open'));
      expect(event.start, isA<StartsAt>());
      expect(event.days, isNull);
    });

    test(
      'the fake returns what the caller can see, in order, each once',
      () async {
        final event = ChatCardEvent.fromRow(cardRow());
        final cards = FakeChatCardsRepository(events: [event]);
        expect(await cards.cardEvents(['e2', 'x', 'e2']), [event]);
        cards.unseen.add('e2');
        expect(await cards.cardEvents(['e2']), isEmpty);
      },
    );
  });
}
