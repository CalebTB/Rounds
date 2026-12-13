import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_bubble.dart';
import 'chat_jump.dart';

/// A sent message's bubble as a place a quote can take the thread to
/// ([ChatJump]), and the glow it gets there (Motion 41: "The original
/// glows lavender, then fades", Fade, `durationSlow` twice): a `lavender`
/// ring grows round the bubble to `ChatReplyAmounts.glowSpread` a quarter
/// of the way through, then shrinks away. With Reduce Motion on the ring
/// is there whole and crossfades in and out instead.
class ChatJumpGlow extends StatefulWidget {
  const ChatJumpGlow({
    super.key,
    required this.jump,
    required this.messageId,
    required this.own,
    required this.tail,
    required this.child,
  });

  final ChatJump jump;
  final String messageId;

  /// Whose bubble it is and whether it ends its run, for its corners.
  final bool own;
  final bool tail;
  final Widget child;

  @override
  State<ChatJumpGlow> createState() => _ChatJumpGlowState();
}

class _ChatJumpGlowState extends State<ChatJumpGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: AppDurations.durationSlow * 2,
    animationBehavior: ReduceMotion.behavior,
  );

  late final Animation<double> _strength = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0, end: 1),
      weight: ChatReplyAmounts.glowPeakAt,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1, end: 0),
      weight: 1 - ChatReplyAmounts.glowPeakAt,
    ),
  ]).animate(_glow);

  int _seenRun = 0;

  @override
  void initState() {
    super.initState();
    widget.jump.addListener(_heard);
    widget.jump.register(widget.messageId, context);
    _seenRun = widget.jump.glowRun;
  }

  @override
  void didUpdateWidget(ChatJumpGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jump != widget.jump ||
        oldWidget.messageId != widget.messageId) {
      oldWidget.jump
        ..removeListener(_heard)
        ..unregister(oldWidget.messageId, context);
      widget.jump
        ..addListener(_heard)
        ..register(widget.messageId, context);
    }
  }

  @override
  void dispose() {
    widget.jump
      ..removeListener(_heard)
      ..unregister(widget.messageId, context);
    _glow.dispose();
    super.dispose();
  }

  void _heard() {
    final jump = widget.jump;
    // Built again by a jump (the thread reaching further), this bubble may
    // have taken another's place in the map.
    jump.register(widget.messageId, context);
    if (jump.glowRun == _seenRun) return;
    _seenRun = jump.glowRun;
    if (jump.glowing == widget.messageId) _glow.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = ChatBubble.shapeOf(own: widget.own, tail: widget.tail);
    final still = ReduceMotion.isOn(context);
    return AnimatedBuilder(
      animation: _strength,
      builder: (context, child) {
        final strength = _strength.value;
        // Always the same box, so the bubble under it keeps its state.
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: strength <= 0
                ? null
                : [
                    BoxShadow(
                      color: still
                          ? c.lavender.withValues(alpha: strength)
                          : c.lavender,
                      spreadRadius:
                          ChatReplyAmounts.glowSpread * (still ? 1 : strength),
                    ),
                  ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
