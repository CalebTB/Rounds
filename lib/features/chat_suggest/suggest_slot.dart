import 'package:material_ui/material_ui.dart';

import '../chat/chat_rows.dart';

/// The place under your own message where piece 6's chips rise (Chat
/// piece 6, Builds 1; V2ChatSuggest, Motion 44). The thread puts one under
/// every message of yours, so a row keeps its place in the tree as it
/// sends; chips show only under your [newest] sent one, on the phone that
/// sent it, and never under a friend's.
///
/// Piece 6 Part A's. Part G's stand-in shows nothing.
class SuggestSlot extends StatelessWidget {
  const SuggestSlot({super.key, required this.row, required this.newest});

  /// Your message: sent ([ChatTextRow.message]) or still waiting.
  final ChatTextRow row;

  /// Whether it is your newest sent message in the thread.
  final bool newest;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
