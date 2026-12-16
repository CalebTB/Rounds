import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Swiping a message right answers it (Motion 40 · Swipe to reply): the
/// message follows the finger, up to `ChatReplyAmounts.swipeMost`, and
/// past `ChatReplyAmounts.swipeLine` the reply arrow pops in where it
/// started (Pop, `durationFast`), with a light haptic. Letting go past the
/// line calls [onReply]; before it nothing happens. Either way the message
/// springs back (Settle, `durationBase`).
///
/// It is a horizontal drag, so the thread's scroll still takes an upward
/// or downward one, and the hold and the double tap underneath still get
/// theirs. A swipe that starts at the screen's left edge is the page's
/// back swipe, which sits over the thread and takes it first.
///
/// With Reduce Motion on the message doesn't slide: the arrow crossfades
/// in past the line, and out again.
///
/// [onReply] null (one still waiting, one you reported) turns the swipe
/// off; grey lines and kinds this build can't show never get one. A screen reader gets Reply as an
/// action instead of the swipe.
class ChatSwipeToReply extends StatefulWidget {
  const ChatSwipeToReply({
    super.key,
    required this.onReply,
    required this.child,
  });

  final VoidCallback? onReply;
  final Widget child;

  @override
  State<ChatSwipeToReply> createState() => _ChatSwipeToReplyState();
}

class _ChatSwipeToReplyState extends State<ChatSwipeToReply>
    with TickerProviderStateMixin {
  /// How far the message is, in points.
  late final AnimationController _shift = AnimationController.unbounded(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  );

  /// The arrow, from gone (0) to in (1).
  late final AnimationController _arrow = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
  );

  /// How far the finger has gone, which the message follows unless Reduce
  /// Motion holds it still.
  double _dragged = 0;

  @override
  void dispose() {
    _shift.dispose();
    _arrow.dispose();
    super.dispose();
  }

  /// 1 when right is towards the end of a line, -1 when it isn't.
  double get _rightward =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  bool get _past => _dragged >= ChatReplyAmounts.swipeLine;

  void _start(DragStartDetails details) {
    _shift.stop();
    _dragged = _shift.value;
  }

  void _update(DragUpdateDetails details) {
    final wasPast = _past;
    _dragged = (_dragged + _rightward * details.delta.dx).clamp(
      0.0,
      ChatReplyAmounts.swipeMost,
    );
    if (!ReduceMotion.isOn(context)) _shift.value = _dragged;
    if (_past && !wasPast) {
      unawaited(HapticFeedback.lightImpact());
      unawaited(_arrow.forward());
    } else if (!_past && wasPast) {
      unawaited(_arrow.reverse());
    }
  }

  void _end(DragEndDetails details) => _letGo(reply: _past);

  void _cancel() => _letGo(reply: false);

  void _letGo({required bool reply}) {
    _dragged = 0;
    unawaited(_arrow.reverse());
    unawaited(
      _shift.animateTo(
        0,
        duration: AppDurations.durationBase,
        curve: AppEasing.easeSettle,
      ),
    );
    if (reply) widget.onReply?.call();
  }

  @override
  Widget build(BuildContext context) {
    // The same tree with or without [onReply], so a message that is sent
    // while it shows keeps its state: only the swipe is off.
    final onReply = widget.onReply;
    final on = onReply != null;
    final c = context.colors;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    final arrowIn = CurvedAnimation(
      parent: _arrow,
      curve: plan.curve,
      reverseCurve: AppEasing.easeSettle,
    );
    final arrow = DecoratedBox(
      decoration: BoxDecoration(color: c.fill, shape: BoxShape.circle),
      child: SizedBox(
        width: AppSizes.iconButton,
        height: AppSizes.iconButton,
        child: Center(
          child: AppIcon(AppIcons.reply, color: c.text, size: AppSizes.iconSm),
        ),
      ),
    );
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: AppLocalizations.of(context).chatReply):
            ?onReply,
      },
      child: GestureDetector(
        onHorizontalDragStart: on ? _start : null,
        onHorizontalDragUpdate: on ? _update : null,
        onHorizontalDragEnd: on ? _end : null,
        onHorizontalDragCancel: on ? _cancel : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              start: 0,
              bottom: AppSpacing.space1 / 2,
              child: ExcludeSemantics(
                child: FadeTransition(
                  opacity: _arrow,
                  child: plan.moves
                      ? ScaleTransition(scale: arrowIn, child: arrow)
                      : arrow,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _shift,
              builder: (context, child) => Transform.translate(
                offset: Offset(_rightward * _shift.value, 0),
                child: child,
              ),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}
