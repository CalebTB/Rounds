import 'package:material_ui/material_ui.dart';

import '../chat/chat_rows.dart';

/// The grey line for a plan made from a message (Chat piece 4, Builds 7;
/// V2ChatMadeLines): "You added **chips** to the bring list", with what
/// was made underlined as a link that opens it, under the message it came
/// from. It reads the name from the thing itself, under its own access
/// rules; someone who can't see it reads the line with no name and no
/// link. Motion 45 lands it on your phone.
///
/// Part B's. Part G's stand-in draws nothing.
class MadeLineText extends StatelessWidget {
  const MadeLineText({super.key, required this.row, required this.viewerId});

  final ChatMadeRow row;

  /// The signed-in person: their own reads "You …".
  final String? viewerId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
