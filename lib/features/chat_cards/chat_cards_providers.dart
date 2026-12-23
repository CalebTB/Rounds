import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../chat/chat_room.dart';
import 'chat_card_controller.dart';
import 'chat_cards_repository.dart';
import 'chat_room_cards.dart';
import 'supabase_chat_cards_repository.dart';

/// The chat's cards on the server (Chat piece 5).
final chatCardsRepositoryProvider = Provider<ChatCardsRepository>(
  (ref) => SupabaseChatCardsRepository(Supabase.instance.client),
);

/// The cards of one open chat, read with its messages and kept until it
/// closes (Chat piece 7, `ChatRoomCards`).
final chatRoomCardsProvider = NotifierProvider.autoDispose
    .family<ChatRoomCards, Map<String, KeptChatCard>, ChatRoom>(
      ChatRoomCards.new,
    );

/// A card in an open chat: which chat, and the event it is of.
typedef ChatCardKey = ({ChatRoom room, String eventId});

/// One event's card in a chat while it is on screen, kept live
/// (`ChatCardController`): null while its first read is on its way; with a
/// null card when there is none to show, so its grey line stays.
final chatCardProvider = NotifierProvider.autoDispose
    .family<ChatCardController, KeptChatCard?, ChatCardKey>(
      ChatCardController.new,
    );
