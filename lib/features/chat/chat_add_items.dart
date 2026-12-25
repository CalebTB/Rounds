import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_add_menu.dart';
import 'chat_room.dart';

/// What the + beside the message box offers in [room] (V2ChatAddMenu;
/// Chat piece 2, Builds 10), top to bottom. Empty leaves the + out.
///
/// In a crew chat: Make an event ([onMakeEvent]), Start a date poll
/// ([onStartDatePoll]), Ask who's free ([onAskWhosFree]) and Poll
/// ([onPoll]), in that order (Caleb, Dec 16, 2026). An event chat offers
/// Poll alone: it stays about its own event, so a new plan starts in the
/// crew chat (Caleb, Dec 15).
List<ChatAddItem> chatAddItems(
  AppLocalizations words, {
  required ChatRoom room,
  required VoidCallback? onPoll,
  required VoidCallback? onAskWhosFree,
  VoidCallback? onMakeEvent,
  VoidCallback? onStartDatePoll,
}) {
  final crew = room is GroupChatRoom;
  return [
    if (crew && onMakeEvent != null)
      (
        label: words.chatPlanEvent,
        line: words.chatAddMakeEventLine,
        icon: AppIcons.planEvent,
        onTap: onMakeEvent,
      ),
    if (crew && onStartDatePoll != null)
      (
        label: words.chatPlanPoll,
        line: words.chatAddDatePollLine,
        icon: AppIcons.planPoll,
        onTap: onStartDatePoll,
      ),
    if (crew && onAskWhosFree != null)
      (
        label: words.crewChatAskWhosFree,
        line: words.chatAddAskWhosFreeLine,
        icon: AppIcons.hand,
        onTap: onAskWhosFree,
      ),
    if (onPoll != null)
      (
        label: words.chatAddPoll,
        line: words.chatAddPollLine,
        icon: AppIcons.chatPoll,
        onTap: onPoll,
      ),
  ];
}
