import 'package:material_ui/material_ui.dart';

import '../chat/chat_rows.dart';

/// What the thread shows for a plan made from a message (Chat pieces 4
/// and 5). From piece 5, an `event_made` or `poll_started` line the reader
/// can see the event of shows as its live card (V2ChatCardRsvp,
/// V2ChatCardPoll) in place of the line; anything else shows [line].
///
/// Piece 5 Part B's. Part G's stand-in always shows [line].
class MadeCard extends StatelessWidget {
  const MadeCard({
    super.key,
    required this.row,
    required this.viewerId,
    required this.line,
  });

  final ChatMadeRow row;

  /// The signed-in person.
  final String? viewerId;

  /// The grey line (`MadeLineText`), for whatever has no card.
  final Widget line;

  @override
  Widget build(BuildContext context) => line;
}
