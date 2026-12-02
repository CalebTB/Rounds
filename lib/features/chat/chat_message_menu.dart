import 'package:flutter/widgets.dart';

import 'chat_message.dart';

/// Wraps one message's bubble in the thread. A tap opens the phone's own
/// small menu just above it: Copy, plus Report on a friend's message or
/// Delete on your own (`MvpChatMenu`, `MvpChatMenuOwn`). Delete and Report
/// ask first (`MvpChatDelete`, `MvpChatReport`), make the call, and tell
/// the thread through [onDeleted] or [onReported] so it reads again.
///
/// Grey lines, waiting and failed messages are never wrapped: the thread
/// passes only sent text messages.
class ChatMessageMenu extends StatelessWidget {
  const ChatMessageMenu({
    required this.message,
    required this.own,
    required this.senderName,
    required this.onDeleted,
    required this.onReported,
    required this.child,
    super.key,
  });

  /// The sent text message the bubble shows.
  final ChatMessage message;

  /// Whether the signed-in person wrote it: Delete instead of Report.
  final bool own;

  /// The sender's first name, for the Report sheet's words.
  final String senderName;

  /// After Delete went through: the message is gone for everyone.
  final VoidCallback onDeleted;

  /// After Report went through: the message is hidden for the reporter.
  final VoidCallback onReported;

  /// The bubble.
  final Widget child;

  // Sprint 9 builder B: the menu, the two sheets and their calls.
  @override
  Widget build(BuildContext context) => child;
}
