import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_add_menu.dart';
import 'chat_room.dart';

/// What the + beside the message box offers in [room] (V2ChatAddMenu;
/// Chat piece 2, Builds 10), top to bottom. Empty leaves the + out.
///
/// Poll first in both rooms, "Ask a question with choices" ([onPoll]);
/// then, in a crew chat, Ask who's free ([onAskWhosFree]). An event chat
/// offers Poll alone.
List<ChatAddItem> chatAddItems(
  AppLocalizations words, {
  required ChatRoom room,
  required VoidCallback? onPoll,
  required VoidCallback? onAskWhosFree,
}) => [
  if (onPoll != null)
    (
      label: words.chatAddPoll,
      line: words.chatAddPollLine,
      icon: AppIcons.chatPoll,
      onTap: onPoll,
    ),
  if (room is GroupChatRoom && onAskWhosFree != null)
    (
      label: words.crewChatAskWhosFree,
      line: words.chatAddAskWhosFreeLine,
      icon: AppIcons.hand,
      onTap: onAskWhosFree,
    ),
];
