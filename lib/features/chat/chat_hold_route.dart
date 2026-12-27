import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import 'chat_any_emoji.dart';
import 'chat_hold_menu.dart';
import 'chat_hold_timing.dart';
import 'chat_reaction.dart';

/// Opens the hold menu over the whole screen for [held] (V2ChatHold,
/// V2ChatHoldOwn), with a medium haptic as it opens (Motion 38's build
/// notes). It closes on a tap outside the menu, the back gesture, or any
/// of its choices.
///
/// Motion 38 runs as it opens (`ChatHoldTiming`); letting go fades it all
/// away in `durationFast`. With Reduce Motion on nothing lifts or pops:
/// the menu crossfades in and out in `durationFast`.
///
/// The row opens with seven spots where the chat's group has Rounds+, or
/// an emoji of yours sits in the seventh (limits-1): the run is then one
/// `durationStagger` longer. Once an emoji is picked from the keyboard
/// the menu clears in `durationBase`, as the emoji flies to its place
/// (Motion 74).
Future<void> showChatHoldMenu(BuildContext context, ChatHeld held) {
  HapticFeedback.mediumImpact();
  final navigator = Navigator.of(context, rootNavigator: true);
  final seven =
      held.mine is EmojiReaction ||
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(chatAnyEmojiProvider(held.room));
  return navigator.push(
    _ChatHoldRoute(
      held: held,
      timing: seven ? ChatHoldTiming.seven : ChatHoldTiming.six,
      reduceMotion: ReduceMotion.isOn(context),
      dismissLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

class _ChatHoldRoute extends PopupRoute<void> with KeepsMotionLength<void> {
  _ChatHoldRoute({
    required this.held,
    required this.timing,
    required this.reduceMotion,
    required this.dismissLabel,
    this.themes,
  });

  final ChatHeld held;
  final ChatHoldTiming timing;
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
      reduceMotion ? MotionPlan.fade.duration : timing.opening;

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
    // An emoji picked: the menu clears more slowly, as the emoji flies.
    void land() {
      if (!reduceMotion) controller?.reverseDuration = ChatHoldTiming.landing;
      close();
    }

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
              room: held.room,
              body: held.body,
              own: held.own,
              tail: held.tail,
              senderName: held.senderName,
              senderColor: held.senderColor,
              senderId: held.senderId,
              mine: held.mine,
              onReact: (reaction) => then(() => held.onReact(reaction))(),
              onEmoji: (emoji, from) {
                land();
                held.onEmoji(emoji, from);
              },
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
            timing: timing,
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
