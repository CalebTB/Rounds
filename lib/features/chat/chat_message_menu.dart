import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_delete_flow.dart';
import 'chat_menu_controller.dart';
import 'chat_menu_items.dart';
import 'chat_message.dart';
import 'chat_report_flow.dart';

/// Wraps one message's bubble in the thread. A tap opens the phone's own
/// small menu just above it: Copy, plus Report on a friend's message or
/// Delete on your own (`MvpChatMenu`, `MvpChatMenuOwn`). Delete and Report
/// ask first (`MvpChatDelete`, `MvpChatReport`), make the call, and tell
/// the thread through [onDeleted] or [onReported] so it reads again.
///
/// A long press does what a tap does. The menu closes on a tap outside
/// it, when the thread scrolls, and when another screen or sheet comes
/// over the chat (`ChatMenuController`). Copy puts the text on the phone's
/// clipboard and says so in the nearest `ToastHost`.
///
/// While the menu shows, [isShownOf] is true under it, so the bubble can
/// take the boards' tint for a tapped message (`fill` for a friend's,
/// `lavender` for your own).
///
/// Grey lines, waiting and failed messages are never wrapped: the thread
/// passes only sent text messages.
class ChatMessageMenu extends StatefulWidget {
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

  /// Whether the menu of the message at [context] is showing.
  static bool isShownOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MenuShown>()?.shown ?? false;

  @override
  State<ChatMessageMenu> createState() => _ChatMessageMenuState();
}

class _ChatMessageMenuState extends State<ChatMessageMenu> {
  late final ChatMenuController _menu = ChatMenuController(
    onChanged: () {
      if (mounted) setState(() {});
    },
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another screen or sheet over the chat, or the chat going back.
    if (!(ModalRoute.isCurrentOf(context) ?? true)) _menu.hide();
  }

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  void _toggle(BuildContext bubble) {
    if (_menu.isShown) {
      _menu.hide();
      return;
    }
    final strings = AppLocalizations.of(context);
    _menu.show(
      bubble,
      label: strings.chatMenuLabel,
      items: chatMenuItems(
        strings,
        own: widget.own,
        close: _menu.hide,
        onCopy: () => unawaited(_copy()),
        onDelete: () => unawaited(
          askAndDeleteChatMessage(
            context,
            messageId: widget.message.id,
            onDeleted: widget.onDeleted,
          ),
        ),
        onReport: () => unawaited(
          askAndReportChatMessage(
            context,
            messageId: widget.message.id,
            senderName: widget.senderName,
            onReported: widget.onReported,
            onGone: widget.onDeleted,
          ),
        ),
      ),
    );
  }

  Future<void> _copy() async {
    final toasts = ToastHost.maybeOf(context);
    final copied = AppLocalizations.of(context).chatCopied;
    await Clipboard.setData(ClipboardData(text: widget.message.body));
    toasts?.show(AppToastMessage.confirm(copied));
  }

  @override
  Widget build(BuildContext context) {
    return _MenuShown(
      shown: _menu.isShown,
      child: TapRegion(
        groupId: _menu.tapGroup,
        child: Builder(
          builder: (bubble) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _toggle(bubble),
            onLongPress: () => _toggle(bubble),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Whether the message's menu is showing, for the bubble under it.
class _MenuShown extends InheritedWidget {
  const _MenuShown({required this.shown, required super.child});

  final bool shown;

  @override
  bool updateShouldNotify(_MenuShown oldWidget) => oldWidget.shown != shown;
}
