import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'chat_card_controller.dart';
import 'chat_card_event.dart';
import 'chat_cards_repository.dart';
import 'supabase_chat_cards_repository.dart';

/// The chat's cards on the server (Chat piece 5).
final chatCardsRepositoryProvider = Provider<ChatCardsRepository>(
  (ref) => SupabaseChatCardsRepository(Supabase.instance.client),
);

/// One event's card in a chat, by the event's id, kept live while it
/// shows (`ChatCardController`): null when the reader can't see the
/// event, so its grey line stays. A failed read isn't tried again by
/// itself; the next change reads again.
final chatCardProvider = AsyncNotifierProvider.autoDispose
    .family<ChatCardController, ChatCardEvent?, String>(
      ChatCardController.new,
      retry: noAutomaticRetry,
    );
