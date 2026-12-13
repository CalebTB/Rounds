import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_providers.dart';
import 'chat_thread_controller.dart';

/// Hears one event's chat live, by the event's id, while something watches
/// it (`WhileShown`): each change reads the thread again, keeping what
/// shows while it does, and marks it read (`ChatThreadController.heard`),
/// so a friend's message shows within a couple of seconds with no pull
/// down (Sprint 9).
///
/// A reaction heard changes its one message in place, with no read
/// (`ChatThreadController.heardReaction`, chat piece 1).
///
/// Let go, it stops listening. With no connection it is quiet; joining
/// again signals once, so what came meanwhile is read.
final liveChatProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final repository = ref.watch(chatRepositoryProvider);
  ChatThreadController thread() =>
      ref.read(chatThreadProvider(eventId).notifier);
  final changes = repository
      .changes(eventId)
      .listen((_) => unawaited(thread().heard()));
  final reactions = repository
      .reactionChanges(eventId)
      .listen((change) => thread().heardReaction(change));
  ref.onDispose(() {
    unawaited(changes.cancel());
    unawaited(reactions.cancel());
  });
});
