import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_body.dart';

/// Event chat (MvpChat): one event's thread, pushed over the tabs from the
/// event page's Chat card, with no tab bar (`AppRoutes.chatOn`), the
/// message box sitting above the keyboard.
///
/// It sits outside the tabs' toasts, so it has its own (`ToastHost`),
/// above the thread, where its problems and a message's menu say what
/// went wrong.
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.bg,
    body: ToastHost(child: ChatBody(eventId: eventId)),
  );
}
