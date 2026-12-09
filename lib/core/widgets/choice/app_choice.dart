import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'choice_segment.dart';
import 'choice_track.dart';

/// One answer a choice offers: the [value] it records and the word or two
/// on it ("Going"), from the strings file.
@immutable
class AppChoiceOption<T> {
  const AppChoiceOption({
    required this.value,
    required this.label,
    this.pickedFill,
    this.pickedInk,
  }) : assert((pickedFill == null) == (pickedInk == null));

  final T value;
  final String label;

  /// The ground and the words' ink once this option is picked, in place of
  /// `plum` and `on-plum`: a token pair, such as `mint` with `on-mint`.
  /// Unpicked it is the same as every other option.
  final Color? pickedFill;
  final Color? pickedInk;
}

/// A choice that records an answer, such as the RSVP: Going, Maybe, Can't
/// go (SegmentedControl README, Choice). Two to four [options] side by
/// side in equal widths on a `surface` track with `radius-md` and the
/// `outline` edge; the picked one is `plum` with `on-plum` words. Until the
/// viewer has answered, [picked] is null and nothing is picked.
///
/// Once a label stops fitting its share at a large text size, the options
/// stack as the rows of a list instead of the text shrinking
/// (`ChoiceTrack`).
///
/// It moves as Motion 5 · RSVP pick draws it: the option pressed squeezes;
/// under a first answer the plum pops in, and a changed answer slides it
/// across, both on `easePop` in `durationFast`. With Reduce Motion on the
/// plum crossfades from one option to the other instead. Every pick gives
/// a light haptic, the same for each answer.
///
/// The caller owns the answer. A tap on an option not already picked calls
/// [onPicked] at once; pass that option back as [picked] straight away, so
/// it moves the moment it is tapped, and save behind it. If the save
/// fails, pass the old answer back, null included, and the plum goes back
/// the way any change goes (decision 4). A tap on the picked option does
/// nothing.
///
/// [inCard] is for a choice inside a card, as Secret Santa's "Are you in?"
/// (MvpSanta): the track is `bg` instead of `surface`, so it still reads
/// as a track on the card's `surface` (SegmentedControl README, Choice).
///
/// [tight] is the RSVP inside an event card on Home (MvpHome, Motion 5's
/// Home card): the `bg` track with `radius-sm`, as the SegmentedControl
/// README has a choice inside a card, its segments `radius-xs` and at
/// least `cardChoiceSegmentMin` tall, so the whole is still `tap-min`.
///
/// [small] is a choice at the end of a row, as a date poll's Can and
/// Can't (MvpPoll): with [tight]'s in-card track, its words in `label`
/// with `space-3` either side, and as wide as its words need rather than
/// all the room it is given (put it where the row gives it its own width).
///
/// [ticks] puts a check before the picked option's words, as "Are you
/// in?" draws it (MvpSantaIn, MvpSantaEvent and MvpSantaInEdit); it rises
/// in with the plum (`ChoiceTickLabel`). The RSVP has none (MvpEvent,
/// Motion 5).
///
/// [below] sits under the options inside the same track, its edge and
/// corners around both: the event page's RSVP holds the Secret Santa
/// question there (MvpSantaEventAsk, Motion 35 · Santa ask). Give it its
/// own padding; it is as wide as the track. None unless given.
///
/// A screen reader hears it as Cupertino's segmented control is heard: a
/// radio group named [semanticLabel] ("Your RSVP"), where exactly one
/// answer can be picked, holding one button per option, the picked one
/// "selected". [below] is outside the group, heard after it.
class AppChoice<T> extends StatefulWidget {
  const AppChoice({
    super.key,
    required this.options,
    required this.picked,
    required this.onPicked,
    required this.semanticLabel,
    this.inCard = false,
    this.tight = false,
    this.ticks = false,
    this.small = false,
    this.below,
  });

  final List<AppChoiceOption<T>> options;
  final T? picked;
  final ValueChanged<T> onPicked;
  final String semanticLabel;
  final bool inCard;
  final bool tight;
  final bool ticks;
  final bool small;
  final Widget? below;

  @override
  State<AppChoice<T>> createState() => _AppChoiceState<T>();
}

class _AppChoiceState<T> extends State<AppChoice<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );

  // Where the plum is coming from and going to, in options (0 the first),
  // how much it shows (0 to 1), and the scale it starts at. A change in
  // the middle of a motion starts from where the plum is.
  late double _fromAt;
  late double _toAt;
  late double _fromShown;
  late double _toShown;
  double _fromScale = 1;

  double get _at =>
      lerpDouble(_fromAt, _toAt, AppEasing.easePop.transform(_run.value))!;

  double get _shown => lerpDouble(
    _fromShown,
    _toShown,
    AppEasing.easeSettle.transform(_run.value),
  )!.clamp(0.0, 1.0);

  double get _scale =>
      lerpDouble(_fromScale, 1, AppEasing.easePop.transform(_run.value))!;

  int? _indexOf(T? value) {
    if (value == null) return null;
    final index = widget.options.indexWhere((option) => option.value == value);
    return index < 0 ? null : index;
  }

  @override
  void initState() {
    super.initState();
    assert(
      widget.options.length >= 2 && widget.options.length <= 4,
      'a choice offers two to four options',
    );
    final picked = _indexOf(widget.picked);
    _fromAt = _toAt = (picked ?? 0).toDouble();
    _fromShown = _toShown = picked == null ? 0 : 1;
  }

  @override
  void didUpdateWidget(AppChoice<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = _toShown > 0 ? _toAt : null;
    final now = _indexOf(widget.picked);
    if (now?.toDouble() == was) return;
    final at = _at;
    final shown = _shown;
    final scale = _scale;
    if (now == null) {
      // Back to no answer: the plum fades where it is.
      _fromAt = _toAt = at;
      _toShown = 0;
      _fromScale = scale;
    } else if (was == null) {
      // A first answer: the plum pops in under it.
      _fromAt = _toAt = now.toDouble();
      _toShown = 1;
      _fromScale = MotionAmounts.choicePopFrom;
    } else {
      // A changed answer: the plum slides across.
      _fromAt = at;
      _toAt = now.toDouble();
      _toShown = 1;
      _fromScale = scale;
    }
    _fromShown = shown;
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  /// The pill's colour where it sits: an option's own [AppChoiceOption.
  /// pickedFill], or `plum`, blending from one to the next as it slides.
  Color _pillColor(AppColors c) {
    final options = widget.options;
    Color fillAt(int i) =>
        options[i.clamp(0, options.length - 1)].pickedFill ?? c.plum;
    final at = _at;
    final from = at.floor();
    return Color.lerp(fillAt(from), fillAt(from + 1), at - from)!;
  }

  void _pick(T value) {
    if (value == widget.picked) return;
    unawaited(HapticFeedback.lightImpact());
    widget.onPicked(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final crossfade = ReduceMotion.isOn(context);
    final tight = widget.tight || widget.small;
    final options = [
      for (final option in widget.options)
        ChoiceSegment(
          label: option.label,
          picked: option.value == widget.picked,
          fills: crossfade,
          fill: option.pickedFill,
          pickedInk: option.pickedInk,
          ticks: widget.ticks,
          fillRadius: tight ? AppRadii.radiusXs : AppRadii.radiusSm,
          minHeight: tight
              ? ComponentAmounts.cardChoiceSegmentMin
              : ComponentAmounts.choiceSegmentMin,
          labelStyle: widget.small
              ? AppTextStyles.label
              : AppTextStyles.calloutStrong,
          sidePadding: widget.small ? AppSpacing.space3 : AppSpacing.space2,
          onTap: () => _pick(option.value),
        ),
    ];
    final track = AnimatedBuilder(
      animation: _run,
      builder: (context, _) => ChoiceTrack(
        pillAt: _at,
        // With Reduce Motion on each option fades its own plum.
        pillOpacity: crossfade ? 0 : _shown,
        pillScale: _scale,
        pillColor: _pillColor(c),
        pillRadius: tight ? AppRadii.radiusXs : AppRadii.radiusSm,
        padding: AppSpacing.space1,
        gap: AppSpacing.space1,
        options: options,
      ),
    );
    Widget group(Widget child) => Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      label: widget.semanticLabel,
      child: child,
    );
    Widget box(Widget child) => DecoratedBox(
      decoration: BoxDecoration(
        color: widget.inCard || tight ? c.bg : c.surface,
        borderRadius: BorderRadius.circular(
          tight ? AppRadii.radiusSm : AppRadii.radiusMd,
        ),
        border: Border.all(color: c.outline),
      ),
      child: child,
    );
    final below = widget.below;
    final control = below == null
        ? group(box(track))
        : box(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [group(track), below],
            ),
          );
    // As wide as its words need, its options still equal.
    return widget.small ? IntrinsicWidth(child: control) : control;
  }
}
