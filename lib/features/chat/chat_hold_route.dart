import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import 'chat_hold_menu.dart';
import 'chat_hold_timing.dart';

/// Opens the hold menu over the whole screen for [held] (V2ChatHold,
/// V2ChatHoldOwn), with a medium haptic as it opens (Motion 38's build
/// notes). It closes on a tap outside the menu, the back gesture, or any
/// of its choices.
///
/// Motion 38 runs as it opens (`ChatHoldTiming`); letting go fades it all
/// away in `durationFast`. With Reduce Motion on nothing lifts or pops:
/// the menu crossfades in and out in `durationFast`.
Future<void> showChatHoldMenu(BuildContext context, ChatHeld held) {
  HapticFeedback.mediumImpact();
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    _ChatHoldRoute(
      held: held,
      reduceMotion: ReduceMotion.isOn(context),
      dismissLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

class _ChatHoldRoute extends PopupRoute<void> with KeepsMotionLength<void> {
  _ChatHoldRoute({
    required this.held,
    required this.reduceMotion,
    required this.dismissLabel,
    this.themes,
  });

  final ChatHeld held;
  final bool reduceMotion;
  final String dismissLabel;
  final CapturedThemes? themes;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => dismissLabel;

  @override
  Duration get transitionDuration =>
      reduceMotion ? MotionPlan.fade.duration : ChatHoldTiming.opening;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? MotionPlan.fade.duration : ChatHoldTiming.closing;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    // This menu, fading away; a sheet a choice opens goes over it.
    void close() {
      if (isCurrent) navigator?.pop();
    }

    // Each choice closes the menu, then does its job on the chat under it.
    VoidCallback then(VoidCallback action) => () {
      close();
      action();
    };
    final page = AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final opens =
            !reduceMotion && animation.status == AnimationStatus.forward;
        return FadeTransition(
          opacity: opens
              ? kAlwaysCompleteAnimation
              : animation.drive(CurveTween(curve: MotionPlan.fade.curve)),
          child: ChatHoldMenu(
            held: ChatHeld(
              body: held.body,
              own: held.own,
              tail: held.tail,
              senderName: held.senderName,
              senderColor: held.senderColor,
              senderId: held.senderId,
              mine: held.mine,
              onReact: (reaction) => then(() => held.onReact(reaction))(),
              onReply: then(held.onReply),
              onCopy: switch (held.onCopy) {
                final copy? => then(copy),
                null => null,
              },
              onDelete: then(held.onDelete),
              onReport: then(held.onReport),
              messageTop: held.messageTop,
              card: held.card,
              onCloseCard: switch (held.onCloseCard) {
                final close? => then(close),
                null => null,
              },
              plan: [
                for (final item in held.plan)
                  (label: item.label, icon: item.icon, onTap: then(item.onTap)),
              ],
            ),
            opening: opens ? animation : kAlwaysCompleteAnimation,
            moves: !reduceMotion,
            onClose: close,
          ),
        );
      },
    );
    return themes?.wrap(page) ?? page;
  }
}
