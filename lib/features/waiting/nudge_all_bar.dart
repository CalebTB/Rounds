import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Who hasn't's pinned button (V2NudgeWho, V2NudgeSent; Motion 32 · Nudge
/// all): "Nudge all 4" in `plum` while the host may press it, and once
/// pressed, "Nudged today" with a tick in the disabled look, with "4
/// people got one push each. You can nudge again tomorrow." under it in
/// `caption` and `text-muted` until 24 hours have passed.
///
/// When [done] turns on, as a Nudge all lands, the button settles: after
/// `durationPress` it fades out over `durationFast`, then "Nudged today"
/// and its line fade in over `durationFast`. First built done, it is in
/// place. With Reduce Motion on the two crossfade at once over
/// `durationFast`.
class NudgeAllBar extends StatefulWidget {
  const NudgeAllBar({
    super.key,
    required this.count,
    required this.done,
    required this.doneCount,
    required this.sending,
    required this.onPressed,
  });

  /// How many are waiting, for "Nudge all 4".
  final int count;

  /// Whether Nudge all was pressed in the last 24 hours.
  final bool done;

  /// How many got a push, for its line.
  final int doneCount;

  final bool sending;

  /// Null while it can't be pressed, as offline.
  final VoidCallback? onPressed;

  @override
  State<NudgeAllBar> createState() => _NudgeAllBarState();
}

class _NudgeAllBarState extends State<NudgeAllBar>
    with SingleTickerProviderStateMixin {
  /// The run from the tap to the line in place: the press, the button
  /// out, then Nudged today in.
  static final _run =
      AppDurations.durationPress +
      AppDurations.durationFast +
      AppDurations.durationFast;

  late final AnimationController _settle = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: _run,
    value: widget.done ? 1 : 0,
  );

  @override
  void didUpdateWidget(NudgeAllBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.done == oldWidget.done) return;
    if (widget.done) {
      _settle.forward(from: 0);
    } else {
      _settle.value = 0;
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  /// The share of [_run] that [part] is.
  static double _at(Duration part) => part.inMicroseconds / _run.inMicroseconds;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final still = ReduceMotion.isOn(context);
    final press = _at(AppDurations.durationPress);
    final fast = _at(AppDurations.durationFast);
    // With Reduce Motion both fade over the first `durationFast` of the run.
    final Curve out = still
        ? Interval(0, fast, curve: MotionPlan.fade.curve)
        : Interval(press, press + fast, curve: AppEasing.easeSettle);
    final Curve inn = still
        ? Interval(0, fast, curve: MotionPlan.fade.curve)
        : Interval(press + fast, 1, curve: AppEasing.easeSettle);
    return AnimatedBuilder(
      animation: _settle,
      builder: (context, _) {
        final v = _settle.value;
        final ready = 1 - out.transform(v);
        final nudged = inn.transform(v);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            // Both faces are laid out while they crossfade, so nothing
            // moves; once Nudged today is in, it is the only one.
            Stack(
              alignment: Alignment.center,
              children: [
                if (!widget.done || v < 1)
                  IgnorePointer(
                    ignoring: widget.done,
                    child: ExcludeSemantics(
                      excluding: widget.done,
                      child: Opacity(
                        opacity: ready,
                        child: AppButton(
                          label: strings.nudgeAllButton(widget.count),
                          loadingLabel: strings.nudgeAllSending,
                          loading: widget.sending,
                          onPressed: widget.onPressed,
                          disabledKeepsTone: widget.done,
                        ),
                      ),
                    ),
                  ),
                if (widget.done)
                  Opacity(
                    opacity: nudged,
                    child: AppButton(
                      label: strings.nudgeAllDone,
                      icon: AppIcons.check,
                      onPressed: null,
                    ),
                  ),
              ],
            ),
            if (widget.done)
              Opacity(
                opacity: nudged,
                child: Text(
                  strings.nudgeAllDoneLine(widget.doneCount),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ),
          ],
        );
      },
    );
  }
}
