import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_reaction_art.dart';

/// An emoji picked from the hold menu's seventh spot flying to its place
/// under the message (limits-1, Motion 74): from the slot ([from]) to
/// [to], shrinking from the hold row's size to about a badge's, in
/// `durationBase` on `easeSettle`, over the menu as its blur clears. The
/// badge pops when it lands, so the reaction is given once this is done.
///
/// It draws over everything and takes no touch. With Reduce Motion on
/// nothing flies: whoever calls gives the reaction at once instead.
Future<void> flyChatEmoji(
  BuildContext context, {
  required String emoji,
  required Rect from,
  required Offset to,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return Future.value();
  final landed = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Flight(
      emoji: emoji,
      from: from.center,
      to: to,
      onLanded: () {
        entry
          ..remove()
          ..dispose();
        landed.complete();
      },
    ),
  );
  overlay.insert(entry);
  return landed.future;
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.emoji,
    required this.from,
    required this.to,
    required this.onLanded,
  });

  final String emoji;
  final Offset from;
  final Offset to;
  final VoidCallback onLanded;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase,
    animationBehavior: ReduceMotion.behavior,
  );

  @override
  void initState() {
    super.initState();
    _run.forward().whenCompleteOrCancel(widget.onLanded);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final along = _run.drive(CurveTween(curve: AppEasing.easeSettle));
    const half = Offset(
      ChatReactionAmounts.holdArt / 2,
      ChatReactionAmounts.holdArt / 2,
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: along,
          child: ChatEmojiArt(widget.emoji, size: ChatReactionAmounts.holdArt),
          builder: (context, child) {
            final at = Offset.lerp(widget.from, widget.to, along.value)! - half;
            return Stack(
              children: [
                Positioned(
                  left: at.dx,
                  top: at.dy,
                  child: Transform.scale(
                    scale: Tween<double>(
                      begin: 1,
                      end: ChatReactionAmounts.flightEndScale,
                    ).transform(along.value),
                    child: child,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
