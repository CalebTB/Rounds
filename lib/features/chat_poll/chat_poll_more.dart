import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The choices of a long poll past its first six (V2PollCardTwelve,
/// V2PollCardTwelveOpen; limits-1, Builds 5): folded away until "and 6
/// more choices" is tapped, then open under the first six, `space-2`
/// apart as the first six are, with that much above them too.
///
/// It unfolds on `easeSettle` in `durationBase` and fades in over
/// `durationFast`, and folds the same way back (Motion 75 · Longer polls:
/// "the rest unfolds under the first six"). To a reader further up the
/// thread the poll's question stays where it is and the card opens
/// downward: the chat grows up from its newest message, so the thread
/// moves on by the room the choices take, in the same frame. On its
/// newest message the thread stays there, as it does when any row
/// grows, and the card grows up over what is above it
/// (V2PollCardTwelveOpen).
///
/// With Reduce Motion on nothing grows: the choices take their room at
/// once and fade in over `durationFast`, and fold the same way back.
///
/// Folded, the choices can't be heard, tapped or focused.
class ChatPollMore extends StatefulWidget {
  const ChatPollMore({super.key, required this.open, required this.rows});

  final bool open;

  /// The choices past the first six.
  final List<Widget> rows;

  @override
  State<ChatPollMore> createState() => _ChatPollMoreState();
}

class _ChatPollMoreState extends State<ChatPollMore>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run;

  /// On the choices, whose height is the room they take when open.
  final _rows = GlobalKey();

  /// The share of their height the choices have now.
  late double _room = widget.open ? 1 : 0;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    _run = AnimationController(
      vsync: this,
      animationBehavior: ReduceMotion.behavior,
      duration: AppDurations.durationBase,
      value: widget.open ? 1 : 0,
    )..addListener(_moved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = ReduceMotion.isOn(context);
  }

  @override
  void didUpdateWidget(ChatPollMore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    _run.duration = _still
        ? MotionPlan.fade.duration
        : AppDurations.durationBase;
    if (widget.open) {
      _run.forward();
    } else {
      _run.reverse();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  /// The share of their height the choices take at this point of the run.
  double get _roomNow {
    final value = _run.value;
    if (_still) return widget.open || value > 0 ? 1 : 0;
    return widget.open
        ? AppEasing.easeSettle.transform(value)
        : 1 - AppEasing.easeSettle.transform(1 - value);
  }

  /// How far the fade has come: over `durationFast`, at the start of an
  /// opening and the end of a folding.
  double get _opacity {
    if (_still) return MotionPlan.fade.curve.transform(_run.value);
    final share =
        AppDurations.durationBase.inMicroseconds /
        AppDurations.durationFast.inMicroseconds;
    return (_run.value * share).clamp(0.0, 1.0);
  }

  /// A tick of the run: the choices take more or less room, and where the
  /// card grows upward the thread moves on by as much, before this frame
  /// is laid out, so the question never moves.
  void _moved() {
    final room = _roomNow;
    final change = room - _room;
    if (change == 0) return;
    setState(() => _room = room);
    final height = _rows.currentContext?.size?.height;
    if (height == null || !_growsUp) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null || !position.hasPixels) return;
    // On its newest the thread stays there, and the card grows up.
    if (position.pixels <= position.minScrollExtent) return;
    final by = change * height;
    // Never past the newest: a reader who went back down meanwhile.
    final to = by < 0 && position.pixels + by < position.minScrollExtent
        ? position.minScrollExtent - position.pixels
        : by;
    if (to != 0) position.correctBy(to);
  }

  /// Whether the list this card is in grows upward, so that more room in
  /// the card moves its top rather than what is under it.
  bool get _growsUp {
    RenderObject? above = context.findRenderObject();
    while (above != null && above is! RenderSliver) {
      above = above.parent;
    }
    if (above is! RenderSliver) return false;
    final constraints = above.constraints;
    return applyGrowthDirectionToAxisDirection(
          constraints.axisDirection,
          constraints.growthDirection,
        ) ==
        AxisDirection.up;
  }

  @override
  Widget build(BuildContext context) {
    final folded = _room <= 0 && !widget.open;
    return ExcludeSemantics(
      excluding: !widget.open,
      child: IgnorePointer(
        ignoring: !widget.open,
        child: ExcludeFocus(
          excluding: !widget.open,
          child: ClipRect(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              heightFactor: _room.clamp(0.0, 1.0),
              child: Opacity(
                opacity: folded ? 0 : _opacity,
                child: Padding(
                  key: _rows,
                  padding: const EdgeInsets.only(top: AppSpacing.space2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.space2,
                    children: widget.rows,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
