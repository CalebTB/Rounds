import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The word at the end of a row on New group's Who's in (V2RoundGroup):
/// "Has Rounds" or "Gets the link", in `footnote` and `text-muted`. Once
/// the group is made ([after] given) it crossfades to [after], "Member"
/// or "Invite sent", [order] stagger steps after the first row (Motion 28,
/// `duration-fast` on `ease-settle`, one `duration-stagger` apart). With
/// Reduce Motion on, every row crossfades at once. Its size never changes
/// in the move: only the words fade.
class RoundJoinWord extends StatefulWidget {
  const RoundJoinWord({
    super.key,
    required this.before,
    required this.after,
    required this.order,
  });

  final String before;

  /// The word once the group is made, or null until it is.
  final String? after;
  final int order;

  @override
  State<RoundJoinWord> createState() => _RoundJoinWordState();
}

class _RoundJoinWordState extends State<RoundJoinWord> {
  late String _shown = widget.after ?? widget.before;
  Timer? _wait;

  @override
  void didUpdateWidget(RoundJoinWord oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.after ?? widget.before;
    if (next == _shown) return;
    _wait?.cancel();
    final delay = ReduceMotion.isOn(context)
        ? Duration.zero
        : AppDurations.durationStagger * widget.order;
    _wait = Timer(delay, () {
      if (mounted) setState(() => _shown = next);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerEnd,
        children: [...previous, ?current],
      ),
      child: Text(
        _shown,
        key: ValueKey(_shown),
        style: AppTextStyles.footnote.copyWith(color: c.textMuted),
      ),
    );
  }
}
