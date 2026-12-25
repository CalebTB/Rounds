import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_add_menu.dart';

/// The + beside the message box (Chat piece 2, Builds 10; V2ChatAddMenu):
/// a `tap-min` circle, `fill` with the + in `text`. Tapping it opens the
/// Add menu over the message box, at the button's side, and the button
/// turns `plum` with an X in `on-plum`; the X, a tap anywhere else, or
/// picking an item closes it.
///
/// The menu rises `space-2` into place from clear on `easeSettle` in
/// `durationFast`, as the hold menu's actions do, and the button fills
/// as Send does; with Reduce Motion on both only fade. Offline
/// ([enabled] false) the button is dimmed and does nothing.
class ChatAddButton extends StatefulWidget {
  const ChatAddButton({super.key, required this.items, this.enabled = true});

  final List<ChatAddItem> items;
  final bool enabled;

  @override
  State<ChatAddButton> createState() => _ChatAddButtonState();
}

class _ChatAddButtonState extends State<ChatAddButton>
    with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  late final _opening = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
  );

  bool get _open => _portal.isShowing;

  @override
  void didUpdateWidget(ChatAddButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Going offline closes the menu: nothing in it can be sent.
    if (!widget.enabled && _open) _close();
  }

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_open) return _close();
    unawaited(HapticFeedback.selectionClick());
    setState(_portal.show);
    unawaited(_opening.forward(from: 0));
  }

  void _close() {
    if (!_open) return;
    setState(_portal.hide);
    _opening.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final button = Pressable(
      onTap: widget.enabled ? _toggle : null,
      semanticLabel: _open ? words.chatAddClose : words.chatAdd,
      child: KeptTween<double>(
        tween: Tween(end: _open ? 1 : 0),
        duration: fade.duration,
        curve: fade.curve,
        builder: (context, filled, _) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(c.fill, c.plum, filled),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapMin,
              minHeight: AppSizes.tapMin,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppIcon(
                filled < 1 / 2 ? AppIcons.plus : AppIcons.close,
                size: ChatCardAmounts.addIcon,
                color: Color.lerp(c.text, c.onPlum, filled),
              ),
            ),
          ),
        ),
      ),
    );
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: _menu,
        child: Opacity(
          opacity: widget.enabled ? 1 : ComponentAmounts.subtleDisabledOpacity,
          child: button,
        ),
      ),
    );
  }

  /// The menu over the button, and the clear ground around it that closes
  /// it when tapped.
  Widget _menu(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final rise = CurvedAnimation(parent: _opening, curve: AppEasing.easeSettle);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.topLeft,
          followerAnchor: Alignment.bottomLeft,
          offset: const Offset(0, -AppSpacing.space2),
          child: Align(
            alignment: Alignment.bottomLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedBuilder(
              animation: rise,
              builder: (context, menu) => Transform.translate(
                offset: Offset(
                  0,
                  still ? 0 : AppSpacing.space2 * (1 - rise.value),
                ),
                child: Opacity(opacity: rise.value.clamp(0, 1), child: menu),
              ),
              child: ChatAddMenu(items: widget.items, onPicked: _close),
            ),
          ),
        ),
      ],
    );
  }
}
