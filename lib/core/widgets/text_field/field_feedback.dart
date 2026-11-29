import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_switcher.dart';
import '../motion/reduce_motion.dart';
import 'error_reveal.dart';
import 'field_note.dart';

/// A field's box with the line under it, and Motion 15 · Field error +
/// fix: when an error appears, or changes, the box shakes once and the
/// error drops in from just above its place as it fades in.
///
/// The same error again doesn't shake by itself, since a screen redraws
/// for many reasons. On each try that fails, raise [errorCount] (as the
/// board does on every bad save) and the box shakes again, even when the
/// line is the one already showing, such as a second mistyped code. With
/// [shakeOnChange] off, only an error appearing and a new [errorCount]
/// shake it.
///
/// The board shakes in 380 ms on Glide; the nearest token is
/// `durationBase`, each swing on `easeGlide`. The line comes in on
/// `easeSettle` in `durationFast`. With Reduce Motion on nothing shakes and
/// the line only crossfades.
///
/// Each time it would shake, and when one error gives way to another, the
/// page scrolls the box and its error line into view (`ErrorReveal`), so
/// the line is never left below the fold or behind a pinned button.
class FieldFeedback extends StatefulWidget {
  const FieldFeedback({
    super.key,
    required this.box,
    this.errorText,
    this.errorCount = 0,
    this.helperText,
    this.shakeOnChange = true,
  });

  final Widget box;

  /// What is wrong and how to fix it. Shown in place of [helperText].
  final String? errorText;

  /// How many tries have failed. A new count with an error shakes the box
  /// again.
  final int errorCount;
  final String? helperText;

  /// Whether one error giving way to another shakes the box by itself. Off
  /// for a group whose one line moves on to its next problem as each is
  /// fixed (`AppFieldGroup`); an error appearing where none was, and each
  /// new [errorCount], still shake it.
  final bool shakeOnChange;

  @override
  State<FieldFeedback> createState() => _FieldFeedbackState();
}

class _FieldFeedbackState extends State<FieldFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
  );

  /// Left, right, left, right, each swing eased, back to the middle.
  static final Animatable<double> _swings = () {
    const points = [0.0, ...MotionAmounts.fieldShake, 0.0];
    return TweenSequence<double>([
      for (var i = 0; i < points.length - 1; i++)
        TweenSequenceItem(
          tween: Tween(
            begin: points[i],
            end: points[i + 1],
          ).chain(CurveTween(curve: AppEasing.easeGlide)),
          weight: 1,
        ),
    ]);
  }();

  @override
  void didUpdateWidget(FieldFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    final error = widget.errorText;
    final was = oldWidget.errorText;
    final changed = widget.shakeOnChange ? error != was : was == null;
    final again = changed || widget.errorCount != oldWidget.errorCount;
    if (error != null && again && !ReduceMotion.isOn(context)) {
      _shake.forward(from: 0);
    }
    if (error != null && (again || error != was)) {
      ErrorReveal.ask(context, _line);
    }
  }

  /// The line under the box, to bring into view.
  final _line = GlobalKey();

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final error = widget.errorText;
    final helper = widget.helperText;
    final Widget note;
    if (error != null) {
      note = FieldNote.error(error, key: ValueKey(('error', error)));
    } else if (helper != null) {
      note = FieldNote.helper(helper, key: ValueKey(('helper', helper)));
    } else {
      note = const SizedBox.shrink(key: ValueKey('none'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, child) => Transform.translate(
            offset: Offset(_swings.evaluate(_shake), 0),
            child: child,
          ),
          child: widget.box,
        ),
        KeptSwitcher(
          key: _line,
          duration: plan.duration,
          switchInCurve: plan.curve,
          switchOutCurve: plan.curve,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            fit: StackFit.passthrough,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: plan.moves
                ? AnimatedBuilder(
                    animation: animation,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        0,
                        -MotionAmounts.fieldErrorDrop * (1 - animation.value),
                      ),
                      child: child,
                    ),
                    child: child,
                  )
                : child,
          ),
          child: note,
        ),
      ],
    );
  }
}
