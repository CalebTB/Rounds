import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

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
  /// it when there is no room above (`_anchorsFor`). [label] is what a screen reader hears
  /// for the menu.
  void show(
    BuildContext context, {
    required List<ContextMenuButtonItem> items,
    required String label,
  }) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final scrollable = Scrollable.maybeOf(context);
    final anchors = _anchorsFor(
      box.localToGlobal(Offset.zero) & box.size,
      scrollable?.context.findRenderObject(),
    );
    hide();
    final menu = ContextMenuController(onRemove: _removed);
    _menu = menu;
    _scroll = scrollable?.position?..addListener(hide);
    menu.show(
      context: context,
      contextMenuBuilder: (_) => TapRegion(
        groupId: tapGroup,
        onTapOutside: (_) => hide(),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: label,
          // Its words stop growing where iPhone's own menu's do.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: ComponentAmounts.phoneMenuTextScaleMax,
            child: AdaptiveTextSelectionToolbar.buttonItems(
              anchors: anchors,
              buttonItems: items,
            ),
          ),
        ),
      ),
    );
    onChanged();
  }

  /// Where the menu goes for a message laid out at [bubble] in [thread]:
  /// above the part of it the thread shows, or, with no room there, under
  /// it. A message taller than the thread, at a large text size, has the
  /// menu over it no lower than the thread's middle, so it is never off
  /// the screen.
  static TextSelectionToolbarAnchors _anchorsFor(
    Rect bubble,
    RenderObject? thread,
  ) {
    if (thread is! RenderBox || !thread.hasSize) {
      return TextSelectionToolbarAnchors(
        primaryAnchor: bubble.topCenter,
        secondaryAnchor: bubble.bottomCenter,
      );
    }
    final view = thread.localToGlobal(Offset.zero) & thread.size;
    final cut = bubble.intersect(view);
    final shown = cut.isEmpty ? bubble : cut;
    final under = shown.bottom < view.center.dy
        ? shown.bottom
        : math.max(shown.top, view.center.dy);
    return TextSelectionToolbarAnchors(
      primaryAnchor: shown.topCenter,
      secondaryAnchor: Offset(shown.center.dx, under),
    );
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
