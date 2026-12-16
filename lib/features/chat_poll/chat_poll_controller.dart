import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import 'chat_poll.dart';
import 'chat_poll_failure.dart';
import 'chat_poll_providers.dart';
import 'chat_poll_repository.dart';

/// One poll's card state (Chat piece 2, Builds 17 and 18): read once, then
/// read again each time Realtime says it or a vote on it changed, so a
/// friend's vote lands live (Motion 42).
///
/// Your own vote shows at once ([tap]) and is sent; while it is on its way
/// a read can't undo it, and it is read again once it lands. If it didn't
/// go through, your picks go back as they were and the problem is returned
/// for the card to say.
class ChatPollController extends AsyncNotifier<ChatPoll> {
  ChatPollController(this.key);

  final ChatPollKey key;

  /// Votes and closes still on their way.
  int _sending = 0;

  ChatPollRepository get _repository => ref.read(chatPollRepositoryProvider);

  @override
  Future<ChatPoll> build() {
    ref.listen(
      chatPollChangesProvider(key.room),
      (_, _) => unawaited(readAgain()),
    );
    return ref.watch(chatPollRepositoryProvider).poll(key.pollId);
  }

  /// Reads it again, keeping what shows if that fails. Not while your own
  /// vote is on its way: that read comes once it lands.
  Future<void> readAgain() async {
    if (_sending > 0) return;
    try {
      final read = await _repository.poll(key.pollId);
      if (ref.mounted && _sending == 0) state = AsyncData(read);
    } on ChatPollFailure {
      // Kept as it shows; the next change tries again.
    }
  }

  /// A tap on [choiceId]: votes for it, takes your vote back when it is
  /// yours, and in a one-pick poll moves your vote there. Null once it
  /// went through, or when there is nothing to change.
  Future<ChatPollProblem?> tap(String choiceId) async {
    final shown = state.value;
    final me = ref.read(currentPersonProvider)?.id;
    if (shown == null || me == null || shown.isClosed) return null;
    final was = shown.picksOf(me);
    state = AsyncData(shown.withTap(me, choiceId));
    return _send(
      () => _repository.vote(choiceId),
      undo: (now) => now.withPicks(me, was),
    );
  }

  /// Close, for whoever asked: it shows its result at once and takes no
  /// more votes.
  Future<ChatPollProblem?> close() async {
    final shown = state.value;
    if (shown == null || shown.isClosed) return null;
    state = AsyncData(shown.closed(ref.read(clockProvider).now().toUtc()));
    return _send(() => _repository.close(key.pollId), undo: (_) => shown);
  }

  Future<ChatPollProblem?> _send(
    Future<void> Function() call, {
    required ChatPoll Function(ChatPoll now) undo,
  }) async {
    _sending++;
    ChatPollProblem? problem;
    try {
      await call();
    } on ChatPollFailure catch (failure) {
      problem = failure.problem;
      final now = state.value;
      if (ref.mounted && now != null) state = AsyncData(undo(now));
    } finally {
      _sending--;
    }
    if (ref.mounted) await readAgain();
    return problem;
  }
}
