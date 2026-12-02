import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// The choices in the small menu over a chat message (MvpChatMenu,
/// MvpChatMenuOwn), in the phone's own menu's terms: Copy on every
/// message, then Delete on your [own] or Report on a friend's.
///
/// Each closes the menu first ([close]), then does its job.
List<ContextMenuButtonItem> chatMenuItems(
  AppLocalizations strings, {
  required bool own,
  required VoidCallback close,
  required VoidCallback onCopy,
  required VoidCallback onDelete,
  required VoidCallback onReport,
}) {
  VoidCallback then(VoidCallback action) => () {
    close();
    action();
  };
  return [
    ContextMenuButtonItem(
      type: ContextMenuButtonType.copy,
      label: strings.chatCopy,
      onPressed: then(onCopy),
    ),
    if (own)
      ContextMenuButtonItem(
        type: ContextMenuButtonType.delete,
        label: strings.chatDelete,
        onPressed: then(onDelete),
      )
    else
      ContextMenuButtonItem(
        label: strings.chatReport,
        onPressed: then(onReport),
      ),
  ];
}
