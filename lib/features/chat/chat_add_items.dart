import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_add_menu.dart';
import 'chat_room.dart';

/// What the + beside the message box offers in [room] (V2ChatAddMenu;
/// Chat piece 2, Builds 10), top to bottom. Empty leaves the + out.
///
/// In a crew chat, Ask who's free ([onAskWhosFree]). The menu's other
/// item, Poll, goes first in both rooms ("Ask a question with choices"),
/// and is Part E's: its slot is marked below. Until then an event chat
/// offers nothing, so it has no +.
List<ChatAddItem> chatAddItems(
  AppLocalizations words, {
  required ChatRoom room,
  required VoidCallback? onAskWhosFree,
}) => [
  // Part E's slot: the Poll item, first in both rooms (V2ChatAddMenu).
  if (room is GroupChatRoom && onAskWhosFree != null)
    (
      label: words.crewChatAskWhosFree,
      line: words.chatAddAskWhosFreeLine,
      icon: AppIcons.hand,
      onTap: onAskWhosFree,
    ),
];
