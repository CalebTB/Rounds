import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import '../chat/chat_room.dart';
import 'chat_poll.dart';
import 'chat_poll_controller.dart';
import 'chat_poll_repository.dart';
import 'supabase_chat_poll_repository.dart';

/// The chats' polls on the server.
final chatPollRepositoryProvider = Provider<ChatPollRepository>(
  (ref) => SupabaseChatPollRepository(Supabase.instance.client),
);

/// A poll by its chat and its id: the chat's, so one channel hears every
/// poll in it.
typedef ChatPollKey = ({ChatRoom room, String pollId});

/// Counts each time a poll in the chat, or a vote on one, may have
/// changed (Realtime). Heard while a poll's card shows; the channel closes
/// once none does.
final chatPollChangesProvider = StreamProvider.autoDispose
    .family<int, ChatRoom>((ref, room) {
      var heard = 0;
      return ref
          .watch(chatPollRepositoryProvider)
          .changes(room)
          .map((_) => ++heard);
    });

/// One poll with its votes, kept live while its card shows
/// (`ChatPollController`). A failed first read isn't tried again by
/// itself: the card offers Try again.
final chatPollProvider = AsyncNotifierProvider.autoDispose
    .family<ChatPollController, ChatPoll, ChatPollKey>(
      ChatPollController.new,
      retry: noAutomaticRetry,
    );
