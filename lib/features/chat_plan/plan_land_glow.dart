import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../chat/chat_bubble.dart';
import 'plan_landings.dart';

/// A sent message's bubble as the place a plan made from it lands (Motion
/// 45 · A plan lands in the chat): once this phone lands one
/// (`PlanLandings.land`), the thread scrolls the message into view if it
/// is off screen, and after the line has unfolded under it (`durationBase`)
/// it glows once. The glow is Motion 41's (`ChatJumpGlow`): a `lavender`
/// ring grows round the bubble to `ChatReplyAmounts.glowSpread` a quarter
/// of the way through `durationSlow` twice, then shrinks away.
///
/// With Reduce Motion on there is no glow. Friends' phones never land
/// anything, so it never glows there.
class PlanLandGlow extends ConsumerStatefulWidget {
  const PlanLandGlow({
    super.key,
    required this.messageId,
    required this.own,
    required this.tail,
    required this.child,
  });

  final String messageId;

  /// Whose bubble it is and whether it ends its run, for its corners.
  final bool own;
  final bool tail;
  final Widget child;

  @override
  ConsumerState<PlanLandGlow> createState() => _PlanLandGlowState();
}

class _PlanLandGlowState extends ConsumerState<PlanLandGlow>
    with SingleTickerProviderStateMixin {
  late final PlanLandings _landings = ref.read(planLandingsProvider);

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

  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _landings.addListener(_heard);
    WidgetsBinding.instance.addPostFrameCallback((_) => _heard());
  }

  @override
  void dispose() {
    _landings.removeListener(_heard);
    _wait?.cancel();
    _glow.dispose();
    super.dispose();
  }

  /// A landing was heard: this message's glows, once.
  void _heard() {
    if (!mounted || !_landings.takeGlow(widget.messageId)) return;
    if (ReduceMotion.isOn(context)) return;
    unawaited(
      Scrollable.ensureVisible(
        context,
        duration: AppDurations.durationBase,
        curve: AppEasing.easeGlide,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ),
    );
    _wait?.cancel();
    _wait = Timer(AppDurations.durationBase, () {
      if (mounted) unawaited(_glow.forward(from: 0));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = ChatBubble.shapeOf(own: widget.own, tail: widget.tail);
    return AnimatedBuilder(
      animation: _strength,
      child: widget.child,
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
                      color: c.lavender,
                      spreadRadius: ChatReplyAmounts.glowSpread * strength,
                    ),
                  ],
          ),
          child: child,
        );
      },
    );
  }
}
