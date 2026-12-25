import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// When Motion 33 · The chip-in fills starts its parts: after the pay
/// sheet has had `durationBase` to leave.
const Duration chipInFillsAfter = AppDurations.durationBase;

/// How long the bar takes to grow to its new total, once the sheet has
/// gone: `durationLoader`, slow enough to watch it fill like a progress
/// bar rather than jump (Caleb, Dec 18; Motion 33 had `durationBase`).
const Duration chipInBarGrows = AppDurations.durationLoader;

/// Words on the chip-in that change when someone chips in (Motion 33,
/// "Amount crossfades"): the old words stay for [chipInFillsAfter], fade
/// out in `durationFast`, and the new ones fade in, in the same place and
/// at the same size, in `durationFast`. They never count up or grow.
///
/// With Reduce Motion on, or the first time it shows, the words are simply
/// there; Reduce Motion gets one fast crossfade.
///
/// A [tail] goes on the same line in its own [tailStyle], sharing the
/// baseline, and wraps under the words when the line runs out of room
/// ("$220 of $220", Caleb on Dec 18).
class ChipInSwapText extends StatefulWidget {
  const ChipInSwapText(
    this.text, {
    super.key,
    required this.style,
    this.tail,
    this.tailStyle,
  });

  final String text;
  final TextStyle style;
  final String? tail;
  final TextStyle? tailStyle;

  /// What the words read, for telling when they change.
  String get _reads => tail == null ? text : '$text $tail';

  @override
  State<ChipInSwapText> createState() => _ChipInSwapTextState();
}

class _ChipInSwapTextState extends State<ChipInSwapText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swap = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: chipInFillsAfter + AppDurations.durationFast * 2,
  )..value = 1;

  late ChipInSwapText _old = widget;

  /// Where the old words have faded out and the new ones start in.
  double get _half =>
      (chipInFillsAfter + AppDurations.durationFast).inMicroseconds /
      _swap.duration!.inMicroseconds;

  @override
  void didUpdateWidget(ChipInSwapText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._reads == widget._reads) return;
    _old = oldWidget;
    if (ReduceMotion.isOn(context)) {
      _swap.value = 1;
    } else {
      _swap.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _swap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ReduceMotion.isOn(context)) {
      final plan = MotionPlan.fade;
      return KeptSwitcher(
        duration: plan.duration,
        switchInCurve: plan.curve,
        switchOutCurve: plan.curve,
        child: _words(widget, key: ValueKey(widget._reads)),
      );
    }
    final start =
        chipInFillsAfter.inMicroseconds / _swap.duration!.inMicroseconds;
    return AnimatedBuilder(
      animation: _swap,
      builder: (context, _) {
        final t = _swap.value;
        final second = t >= _half;
        final fade = second
            ? Interval(_half, 1, curve: AppEasing.easeSettle).transform(t)
            : 1 -
                  Interval(
                    start,
                    _half,
                    curve: AppEasing.easeSettle,
                  ).transform(t);
        return Opacity(opacity: fade, child: _words(second ? widget : _old));
      },
    );
  }

  static Widget _words(ChipInSwapText words, {Key? key}) {
    final tail = words.tail;
    if (tail == null) {
      return Text(words.text, key: key, style: words.style);
    }
    return Text.rich(
      key: key,
      TextSpan(
        children: [
          TextSpan(text: words.text, style: words.style),
          TextSpan(text: ' $tail', style: words.tailStyle),
        ],
      ),
    );
  }
}

/// The chip-in's bar (V2BdayChipIn, V2BdayPlan): `space-2` tall, a `fill`
/// track with round ends and the `mint` part that is in, full once the
/// target is reached or passed (Decided 5).
///
/// When more comes in it grows to the new total on `easeGlide` over
/// [chipInBarGrows], after [chipInFillsAfter] (Motion 33, "Bar grows"): a
/// shape, so it may grow. With Reduce Motion on it is simply at the new
/// total, under the crossfade around it.
class ChipInBar extends StatefulWidget {
  const ChipInBar({super.key, required this.share});

  /// How much of the target is in, from 0 to 1.
  final double share;

  @override
  State<ChipInBar> createState() => _ChipInBarState();
}

class _ChipInBarState extends State<ChipInBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: chipInFillsAfter + chipInBarGrows,
  )..value = 1;

  late double _from = widget.share;

  @override
  void didUpdateWidget(ChipInBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.share == widget.share) return;
    // Where the bar is now, on its way to the old total: it grows on from
    // there rather than jumping to the new one.
    _from = _shownTo(oldWidget.share);
    if (ReduceMotion.isOn(context)) {
      _grow.value = 1;
    } else {
      _grow.forward(from: 0);
    }
  }

  double get _shown => _shownTo(widget.share);

  /// The bar's share this frame, on its way from [_from] to [to].
  double _shownTo(double to) {
    final start =
        chipInFillsAfter.inMicroseconds / _grow.duration!.inMicroseconds;
    final eased = Interval(
      start,
      1,
      curve: AppEasing.easeGlide,
    ).transform(_grow.value);
    return _from + (to - _from) * eased;
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.radiusPill),
        child: ColoredBox(
          color: c.fill,
          child: SizedBox(
            height: AppSpacing.space2,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _grow,
              builder: (context, _) => FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: _shown.clamp(0, 1),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.mint,
                    borderRadius: BorderRadius.circular(AppRadii.radiusPill),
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
