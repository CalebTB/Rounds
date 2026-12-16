import 'dart:async';

import '../../core/theme/theme.dart';
import '../chat/chat_line.dart';
import 'chat_plan_failure.dart';
import 'chat_plan_repository.dart';

/// Writes the grey line for a thing just made from a chat message (Chat
/// piece 4, Decided: two calls, making it and then
/// `mark_made_from_message`), or from the crew chat's +
/// (`mark_made_in_crew_chat`).
///
/// The first try is awaited. When the server can't be reached, it tries
/// again on its own after each of [retryAfter], all within the server's 10
/// minutes, as the chat's outbox does for a message; then it gives up. A
/// line already there (RD077) counts as done (Part A's note). Any other
/// refusal gives up at once: the thing stays made, with no line.
class MadeMarker {
  const MadeMarker(this._plan, {this.retryAfter = MadeLineTiming.retryAfter});

  final ChatPlanRepository _plan;

  /// How long it waits before each try again.
  final List<Duration> retryAfter;

  /// Marks [madeId] as [made] from [messageId]. Completes after the first
  /// try: true when the line is there, false when it isn't (yet). Tries
  /// left go on afterwards; [onRetrying] gets them as one future, true
  /// once one of them wrote the line.
  Future<bool> mark({
    required String messageId,
    required ChatMade made,
    required String madeId,
    void Function(Future<bool> retried)? onRetrying,
  }) => _mark(
    () => _plan.markMadeFromMessage(
      messageId: messageId,
      made: made,
      madeId: madeId,
    ),
    onRetrying,
  );

  /// Marks [madeId], an event or a date poll as [made], in [groupId]'s
  /// crew chat, made from its +. Tries as [mark] does.
  Future<bool> markInCrewChat({
    required String groupId,
    required ChatMade made,
    required String madeId,
    void Function(Future<bool> retried)? onRetrying,
  }) => _mark(
    () => _plan.markMadeInCrewChat(
      groupId: groupId,
      made: made,
      madeId: madeId,
    ),
    onRetrying,
  );

  Future<bool> _mark(
    Future<String> Function() call,
    void Function(Future<bool> retried)? onRetrying,
  ) async {
    Future<_Try> once() => _try(call);
    final first = await once();
    if (first != _Try.again) return first == _Try.done;
    final retried = _retry(once);
    onRetrying?.call(retried);
    unawaited(retried);
    return false;
  }

  Future<bool> _retry(Future<_Try> Function() once) async {
    for (final wait in retryAfter) {
      await Future<void>.delayed(wait);
      final result = await once();
      if (result != _Try.again) return result == _Try.done;
    }
    return false;
  }

  Future<_Try> _try(Future<String> Function() call) async {
    try {
      await call();
      return _Try.done;
    } on ChatPlanFailure catch (failure) {
      return switch (failure.problem) {
        ChatPlanProblem.alreadyMarked => _Try.done,
        ChatPlanProblem.unreachable ||
        ChatPlanProblem.tooManyWrites => _Try.again,
        _ => _Try.refused,
      };
    }
  }
}

enum _Try { done, again, refused }
