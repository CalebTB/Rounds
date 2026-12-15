import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll.dart';
import 'package:rounds/features/chat_poll/chat_poll_failure.dart';
import 'package:rounds/features/chat_poll/chat_poll_repository.dart';

import 'fake_chat_repository.dart';

/// The chats' polls on fakes (Chat piece 2, Part E), as Part A's server
/// functions keep them. A poll's message goes in the fake [chat]: in a
/// crew chat a `poll` card, in an event chat the grey line the server
/// writes (`system`, `data {line: 'poll', poll_id, actor_id}`), read
/// through `ChatMessage.fromRow` as the phone reads it.
class FakeChatPollRepository implements ChatPollRepository {
  FakeChatPollRepository({
    required this.chat,
    required String? Function() caller,
    required DateTime Function() now,
  }) : _caller = caller,
       _now = now;

  final FakeChatRepository chat;
  final String? Function() _caller;
  final DateTime Function() _now;

  String get _me => _caller() ?? testPeople.first.id;

  final _polls = <String, ChatPoll>{};
  final _rooms = <String, ChatRoom>{};
  final _heard = StreamController<ChatRoom?>.broadcast();
  var _made = 0;

  /// Every call, in order.
  final starts =
      <
        ({
          ChatRoom room,
          String clientId,
          String question,
          List<String> choices,
          bool many,
        })
      >[];
  final votes = <String>[];
  final closes = <String>[];

  /// Every poll read.
  int reads = 0;

  /// When set, each write fails with it.
  ChatPollFailure? failure;

  /// When set, each read fails with it.
  ChatPollFailure? readFailure;

  /// The chats heard live now.
  final listening = <ChatRoom>[];

  /// The poll with [id] as stored.
  ChatPoll? pollWith(String id) => _polls[id];

  /// The id of [pollId]'s choice [label].
  String choiceId(String pollId, String label) =>
      _polls[pollId]!.choices.firstWhere((c) => c.label == label).id;

  /// Puts [askerId]'s poll in [room] at [sentAt], with [voted]: who picked
  /// each choice, by its label. Returns its message.
  ChatMessage add({
    required ChatRoom room,
    required String askerId,
    required String question,
    required List<String> choices,
    required DateTime sentAt,
    String? id,
    bool many = false,
    Map<String, List<String>> voted = const {},
    DateTime? closedAt,
  }) {
    final pollId = id ?? 'poll-${++_made}';
    final message = chat.addMessage(
      ChatMessage.fromRow({
        'id': 'poll-message-$pollId',
        ...room.toRow(),
        'user_id': room is GroupChatRoom ? askerId : null,
        'kind': room is GroupChatRoom ? 'poll' : 'system',
        'body': '',
        'client_id': 'poll-client-$pollId',
        'reply_to_id': null,
        'data': room is GroupChatRoom
            ? {'poll_id': pollId}
            : {'line': 'poll', 'poll_id': pollId, 'actor_id': askerId},
        'created_at': sentAt.toUtc().toIso8601String(),
      }),
    );
    final made = [
      for (var i = 0; i < choices.length; i++)
        ChatPollChoice(id: '$pollId-choice-${i + 1}', label: choices[i]),
    ];
    String idOf(String label) => made.firstWhere((c) => c.label == label).id;
    _rooms[pollId] = room;
    _polls[pollId] = ChatPoll(
      id: pollId,
      askerId: askerId,
      question: question,
      choices: List.unmodifiable(made),
      many: many,
      closedAt: closedAt,
      votes: Map.unmodifiable({
        for (final MapEntry(key: label, value: people) in voted.entries)
          if (people.isNotEmpty) idOf(label): List<String>.unmodifiable(people),
      }),
    );
    return message;
  }

  /// [personId] taps [label] on another phone, as `vote_in_chat_poll`
  /// takes it, and it is heard live.
  void voteAs(String pollId, String personId, String label) {
    final was = _polls[pollId]!;
    _polls[pollId] = was.withTap(personId, choiceId(pollId, label));
    announce(_rooms[pollId]!);
  }

  /// Its asker closes [pollId] on another phone, and it is heard live.
  void closeElsewhere(String pollId) {
    _polls[pollId] = _polls[pollId]!.closed(_now());
    announce(_rooms[pollId]!);
  }

  /// Fires [changes] for [room], as Realtime does.
  void announce(ChatRoom room) => _heard.add(room);

  @override
  Future<String> start({
    required ChatRoom room,
    required String clientId,
    required String question,
    required List<String> choices,
    required bool many,
  }) async {
    starts.add((
      room: room,
      clientId: clientId,
      question: question,
      choices: choices,
      many: many,
    ));
    final failed = failure;
    if (failed != null) throw failed;
    final message = add(
      room: room,
      askerId: _me,
      question: question.trim(),
      choices: choices,
      many: many,
      sentAt: _now(),
    );
    chat.announce(message.room.storageKey);
    return (message.card! as ChatPollCard).pollId;
  }

  @override
  Future<ChatPoll> poll(String pollId) async {
    reads++;
    final failed = readFailure;
    if (failed != null) throw failed;
    return _stored(pollId);
  }

  @override
  Future<bool> vote(String choiceId) async {
    votes.add(choiceId);
    final failed = failure;
    if (failed != null) throw failed;
    final was = _polls.values.firstWhere(
      (poll) => poll.choices.any((choice) => choice.id == choiceId),
      orElse: () => throw const ChatPollFailure(ChatPollProblem.notFound),
    );
    if (was.isClosed) throw const ChatPollFailure(ChatPollProblem.closed);
    final now = was.withTap(_me, choiceId);
    _polls[was.id] = now;
    announce(_rooms[was.id]!);
    return now.picksOf(_me).contains(choiceId);
  }

  @override
  Future<void> close(String pollId) async {
    closes.add(pollId);
    final failed = failure;
    if (failed != null) throw failed;
    final was = _stored(pollId);
    if (was.askerId != _me) {
      throw const ChatPollFailure(ChatPollProblem.notAsker);
    }
    if (!was.isClosed) _polls[pollId] = was.closed(_now());
    announce(_rooms[pollId]!);
  }

  @override
  Stream<void> changes(ChatRoom room) {
    StreamSubscription<ChatRoom?>? heard;
    late final StreamController<void> out;
    out = StreamController<void>(
      onListen: () {
        listening.add(room);
        heard = _heard.stream
            .where((heard) => heard == null || heard == room)
            .listen((_) => out.add(null));
      },
      onCancel: () async {
        listening.remove(room);
        await heard?.cancel();
      },
    );
    return out.stream;
  }

  ChatPoll _stored(String id) =>
      _polls[id] ?? (throw const ChatPollFailure(ChatPollProblem.notFound));
}
