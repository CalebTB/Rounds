import 'package:material_ui/material_ui.dart';

/// Shows the phone's own small menu just above one chat message, and
/// closes it again: on a tap outside it and the message, when the thread
/// scrolls, and when asked ([hide]), as the message does when its route
/// stops being the one on top or the message leaves the thread.
///
/// It is Flutter's own context menu (`ContextMenuController`) with the
/// phone's own toolbar (`AdaptiveTextSelectionToolbar.buttonItems`), so it
/// takes iPhone's look on an iPhone and Android's on Android (build notes,
/// set 5). Only one shows in the whole app at a time: showing one closes
/// any other.
class ChatMenuController {
  ChatMenuController({required this.onChanged});

  /// Called when the menu shows or closes, while the message is still in
  /// the thread.
  final VoidCallback onChanged;

  /// Ties the menu and the message together, so a tap on either isn't a
  /// tap outside.
  final Object tapGroup = Object();

  ContextMenuController? _menu;
  ScrollPosition? _scroll;
  bool _disposed = false;

  /// Whether this message's menu is showing.
  bool get isShown => _menu?.isShown ?? false;

  /// Shows [items] just above the message laid out at [context], or under
  /// it when there is no room above. [label] is what a screen reader hears
  /// for the menu.
  void show(
    BuildContext context, {
    required List<ContextMenuButtonItem> items,
    required String label,
  }) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final bubble = box.localToGlobal(Offset.zero) & box.size;
    hide();
    final menu = ContextMenuController(onRemove: _removed);
    _menu = menu;
    _scroll = Scrollable.maybeOf(context)?.position?..addListener(hide);
    menu.show(
      context: context,
      contextMenuBuilder: (_) => TapRegion(
        groupId: tapGroup,
        onTapOutside: (_) => hide(),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: label,
          child: AdaptiveTextSelectionToolbar.buttonItems(
            anchors: TextSelectionToolbarAnchors(
              primaryAnchor: bubble.topCenter,
              secondaryAnchor: bubble.bottomCenter,
            ),
            buttonItems: items,
          ),
        ),
      ),
    );
    onChanged();
  }

  /// Closes the menu, if it is showing.
  void hide() => _menu?.remove();

  /// Closes the menu for good, without telling [onChanged]: the message
  /// is leaving the thread.
  void dispose() {
    _disposed = true;
    hide();
  }

  void _removed() {
    _scroll?.removeListener(hide);
    _scroll = null;
    _menu = null;
    if (!_disposed) onChanged();
  }
}
