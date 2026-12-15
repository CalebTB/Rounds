import 'package:material_ui/material_ui.dart';

import 'chat_card_event.dart';

/// Who hasn't answered, on the host's event card (Chat piece 6, Builds 6;
/// V2ChatCardWaiting): their faces, "3 haven't answered", "One push each.
/// Rounds asks politely." and Nudge 3. Only the host sees it, only while
/// someone hasn't answered, and only before the event starts. Piece 5's
/// event card shows it under its answers.
///
/// Piece 6 Part B's. Part G's stand-in shows nothing.
class HostRow extends StatelessWidget {
  const HostRow({super.key, required this.event, required this.viewerId});

  final ChatCardEvent event;

  /// The signed-in person: the row is for [ChatCardEvent.hostId] alone.
  final String? viewerId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
