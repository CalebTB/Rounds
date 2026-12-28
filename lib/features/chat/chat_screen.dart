import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_body.dart';
import 'chat_room.dart';

/// Event chat (MvpChat): one event's thread, pushed over the tabs from the
/// event page's Chat card, with no tab bar (`AppRoutes.chatOn`), the
/// message box sitting above the keyboard. It shows the chat in [room]:
/// an event's, or from Chat piece 2's Part C a group's crew chat.
///
/// It sits outside the tabs' toasts, so it has its own (`ToastHost`),
/// above the thread, where its problems and a message's menu say what
/// went wrong.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.room, this.foundId});

  /// The chat it shows.
  final ChatRoom room;

  /// The message a search result opened it for, by its id, which it opens
  /// on (search-1 Part C); null opens it on its newest.
  final String? foundId;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.bg,
    body: ToastHost(
      child: ChatBody(room: room, foundId: foundId),
    ),
  );
}
