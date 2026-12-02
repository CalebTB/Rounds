import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import 'chat_outbox_controller.dart';

/// Sends the signed-in person's waiting chat messages each time the phone
/// is back online, and once when it starts online with some left from
/// before the app closed (Sprint 9: "Typed offline, a message reads
/// 'Waiting to send' and goes out when the phone is back"). Whoever signs
/// in next on the phone has theirs sent in turn.
final chatOutboxSenderProvider = Provider.autoDispose<void>((ref) {
  final personId = ref.watch(
    currentPersonProvider.select((person) => person?.id),
  );
  if (personId == null) return;
  final outbox = ref.read(chatOutboxControllerProvider.notifier);
  ref.listen<AsyncValue<bool>>(isOnlineProvider, (before, now) {
    if (now.value == true && before?.value != true) {
      unawaited(outbox.drain());
    }
  }, fireImmediately: true);
});

/// Around the tabs, beside their other app-wide listeners
/// (`LiveMembership`): keeps [chatOutboxSenderProvider] going while
/// someone is signed in, wherever they are in the app, chat included.
class ChatOutboxSending extends ConsumerWidget {
  const ChatOutboxSending({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(chatOutboxSenderProvider);
    return child;
  }
}
