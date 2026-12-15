import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_plan/chat_plan_failure.dart';
import 'package:rounds/features/chat_plan/chat_plan_repository.dart';

import 'fake_chat_repository.dart';

/// Chat piece 4's server functions on fakes, as Part A builds them (Part
/// G's note): each writes its grey line into the fake [chat] as the server
/// writes it (`system`, `data {line, actor_id, actor_name, source_id,
/// made_id}`), read through `ChatMessage.fromRow` as the phone reads it,
/// so the thread places it under its message.
///
/// It keeps Part A's refusals that a phone test can reach: no such
/// message, a line or card, a bring item or cost from a crew chat, Split
/// it on someone else's message, and a second line for one thing. It
/// doesn't keep the bring list itself: a test that needs it pairs this
/// with `FakeBringRepository`.
class FakeChatPlanRepository implements ChatPlanRepository {
  FakeChatPlanRepository({
    required this.chat,
    required String? Function() caller,
    required DateTime Function() now,
  }) : _caller = caller,
       _now = now;

  final FakeChatRepository chat;
  final String? Function() _caller;
  final DateTime Function() _now;

  String get _me => _caller() ?? testPeople.first.id;

  var _made = 0;
  final _marked = <String>{};

  /// Every call, in order.
  final brings = <({String messageId, String label, bool bringIt})>[];
  final marks = <({String messageId, ChatMade made, String madeId})>[];

  /// The lines written, in order.
  final lines = <ChatMessage>[];

  /// When set, each call fails with it.
  ChatPlanFailure? failure;

  @override
  Future<String> bringFromMessage({
    required String messageId,
    required String label,
    required bool bringIt,
  }) async {
    brings.add((messageId: messageId, label: label, bringIt: bringIt));
    final source = _source(messageId);
    if (source.room is! EventChatRoom) {
      throw const ChatPlanFailure(ChatPlanProblem.noEventHere);
    }
    final itemId = 'bring-${++_made}';
    _line(source, ChatMade.bring, itemId);
    return itemId;
  }

  @override
  Future<String> markMadeFromMessage({
    required String messageId,
    required ChatMade made,
    required String madeId,
  }) async {
    marks.add((messageId: messageId, made: made, madeId: madeId));
    if (made == ChatMade.bring) {
      throw const ChatPlanFailure(ChatPlanProblem.unreachable);
    }
    final source = _source(messageId);
    if (made == ChatMade.cost) {
      if (source.room is! EventChatRoom) {
        throw const ChatPlanFailure(ChatPlanProblem.noEventHere);
      }
      if (source.authorId != _me) {
        throw const ChatPlanFailure(ChatPlanProblem.notYourMessage);
      }
    }
    if (!_marked.add('${made.name} $madeId')) {
      throw const ChatPlanFailure(ChatPlanProblem.alreadyMarked);
    }
    return _line(source, made, madeId).id;
  }

  ChatMessage _source(String messageId) {
    final fail = failure;
    if (fail != null) throw fail;
    final source = chat.messageWith(messageId);
    if (source == null) {
      throw const ChatPlanFailure(ChatPlanProblem.messageNotFound);
    }
    if (source.kind != ChatMessageKind.text) {
      throw const ChatPlanFailure(ChatPlanProblem.notAMessage);
    }
    return source;
  }

  ChatMessage _line(ChatMessage source, ChatMade made, String madeId) {
    final me = _me;
    final line = chat.addMessage(
      ChatMessage.fromRow({
        'id': 'made-line-${++_made}',
        ...source.room.toRow(),
        'user_id': null,
        'kind': 'system',
        'body': '',
        'client_id': null,
        'reply_to_id': null,
        'data': {
          'line': made.lineName,
          'actor_id': me,
          'actor_name': _nameOf(me),
          'source_id': source.id,
          'made_id': madeId,
        },
        'created_at': _now().toUtc().toIso8601String(),
      }),
    );
    lines.add(line);
    chat.announce(source.room.storageKey);
    return line;
  }

  static String? _nameOf(String id) {
    for (final person in testPeople) {
      if (person.id == id) return person.firstName;
    }
    return null;
  }
}
