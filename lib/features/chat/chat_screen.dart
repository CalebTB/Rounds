import 'package:material_ui/material_ui.dart';

/// Event chat (MvpChat): one event's thread, pushed over the tabs from the
/// event page's Chat card, with no tab bar (`AppRoutes.chatOn`).
///
/// A stand-in for the route while the screen is built (Sprint 9).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
