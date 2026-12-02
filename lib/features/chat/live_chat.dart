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
/// Let go, it stops listening. With no connection it is quiet; joining
/// again signals once, so what came meanwhile is read.
final liveChatProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final changes = ref
      .watch(chatRepositoryProvider)
      .changes(eventId)
      .listen(
        (_) =>
            unawaited(ref.read(chatThreadProvider(eventId).notifier).heard()),
      );
  ref.onDispose(changes.cancel);
});
