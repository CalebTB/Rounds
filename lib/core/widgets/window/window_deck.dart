import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'app_window.dart';

/// Windows in a row: a deck (Window README, "Rules"; V2WhatsNewCard).
///
/// The current window sits [inset] from each side. The ones before and
/// after peek in at the sides at `peekScale` size and `peekOpacity`, a
/// `space-3` gap from it. Every window is as tall as the tallest one, laid
/// out together as the board's hidden grid does: on a shorter window its
/// content stays at the top and the space falls at the bottom.
///
/// [index] is the current window. Changing it moves the deck there, one
/// window over in `duration-base` on `ease-glide` as the next grows to full
/// size (Motion 46). A sideways swipe follows the finger and then finishes
/// with the same glide, telling [onIndex] where it landed: a swipe left
/// goes on, a swipe right goes back. With Reduce Motion nothing slides or
/// grows: the deck changes in place and fades in over `duration-fast`.
///
/// Without [peeks] (the largest text sizes) the neighbours step out of
/// view, an [inset] away past the screen's edge, and show only as they
/// slide in. With [fills] as well the deck takes all the height it is
/// given and its content scrolls inside each window (V2WhatsNewLarge).
///
/// A screen reader hears only the current window, as [windowLabel] of it
/// ("Card 2 of 5"), then what is inside.
class WindowDeck extends StatefulWidget {
  const WindowDeck({
    super.key,
    required this.count,
    required this.index,
    required this.onIndex,
    required this.content,
    required this.windowLabel,
    required this.inset,
    this.peeks = true,
    this.fills = false,
  }) : assert(count > 0 && index >= 0 && index < count);

  final int count;
  final int index;
  final ValueChanged<int> onIndex;

  /// What window [int] holds, without its panel.
  final IndexedWidgetBuilder content;
  final String Function(int index) windowLabel;
  final double inset;
  final bool peeks;
  final bool fills;

  @override
  State<WindowDeck> createState() => _WindowDeckState();
}

class _WindowDeckState extends State<WindowDeck> with TickerProviderStateMixin {
  /// Where the deck is, in windows: 1.5 is half way from the second to the
  /// third.
  late final AnimationController _place = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
    animationBehavior: ReduceMotion.behavior,
  );

  /// The Reduce Motion crossfade, run each time the deck changes in place.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    value: 1,
    duration: MotionPlan.fade.duration,
    animationBehavior: ReduceMotion.behavior,
  );

  /// How far a window and its gap are, in points, from the last layout.
  double _step = 1;

  /// The window a drag or a move is heading for.
  int _target = 0;

  /// How far a drag has gone, with Reduce Motion on, where the deck stays.
  double _held = 0;

  bool get _moves => !ReduceMotion.isOn(context);

  @override
  void initState() {
    super.initState();
    _target = widget.index;
  }

  @override
  void didUpdateWidget(WindowDeck old) {
    super.didUpdateWidget(old);
    if (widget.index != _target) _goTo(widget.index);
  }

  void _goTo(int index) {
    _target = index;
    if (_moves) {
      _place.animateTo(
        index.toDouble(),
        duration: AppDurations.durationBase,
        curve: AppEasing.easeGlide,
      );
    } else {
      _place.value = index.toDouble();
      _fade.forward(from: 0);
    }
  }

  void _dragStart(DragStartDetails _) {
    _place.stop();
    _held = 0;
  }

  void _dragUpdate(DragUpdateDetails details) {
    final dx = details.primaryDelta ?? 0;
    if (!_moves) {
      _held += dx;
      return;
    }
    final last = (widget.count - 1).toDouble();
    _place.value = (_place.value - dx / _step).clamp(0.0, last);
  }

  void _dragEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final flung = speed.abs() / _step > GestureAmounts.backFlingWidthsPerSecond;
    final int to;
    if (_moves) {
      final at = _place.value;
      to = flung ? (speed < 0 ? at.floor() + 1 : at.ceil() - 1) : at.round();
    } else {
      final past = _held.abs() > _step * GestureAmounts.backPastShare;
      final way = flung ? -speed.sign : (past ? -_held.sign : 0);
      to = _target + way.toInt();
    }
    final landed = to.clamp(0, widget.count - 1);
    if (_moves || landed != _target) _goTo(landed);
    if (landed != widget.index) widget.onIndex(landed);
  }

  @override
  void dispose() {
    _place.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, room) {
        final width = room.maxWidth - 2 * widget.inset;
        _step = width + (widget.peeks ? AppSpacing.space3 : widget.inset);
        final deck = AnimatedBuilder(
          animation: _place,
          builder: (context, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              if (!widget.fills) _sizer(),
              for (var i = 0; i < widget.count; i++)
                if ((i - _place.value).abs() < 2) _window(i, width),
            ],
          ),
        );
        final faded = FadeTransition(
          opacity: _fade.drive(CurveTween(curve: MotionPlan.fade.curve)),
          child: deck,
        );
        if (widget.count == 1) return faded;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          child: faded,
        );
      },
    );
  }

  /// Every window's content in one hidden window, so the deck is as tall
  /// as the tallest.
  Widget _sizer() => ExcludeSemantics(
    child: Visibility.maintain(
      visible: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.inset),
        child: AppWindow(
          child: Stack(
            children: [
              for (var i = 0; i < widget.count; i++) widget.content(context, i),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _window(int i, double width) {
    final off = i - _place.value;
    final away = off.abs().clamp(0.0, 1.0);
    final current = i == widget.index && off.abs() < 0.5;
    final content = widget.content(context, i);
    final Widget window = AppWindow(
      child: widget.fills
          ? SingleChildScrollView(child: content)
          : Align(alignment: Alignment.topLeft, child: content),
    );
    return Positioned(
      key: ValueKey(i),
      top: 0,
      bottom: 0,
      left: widget.inset + off * _step,
      width: width,
      child: Opacity(
        opacity: 1 - (1 - WhatsNewAmounts.peekOpacity) * away,
        child: Transform.scale(
          scale: 1 - (1 - WhatsNewAmounts.peekScale) * away,
          alignment: off < 0 ? Alignment.centerRight : Alignment.centerLeft,
          child: current
              ? Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: widget.windowLabel(i),
                  child: window,
                )
              : ExcludeSemantics(child: window),
        ),
      ),
    );
  }
}
