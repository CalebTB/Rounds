import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/measured_height.dart';
import '../motion/reduce_motion.dart';
import 'window_fills_layout.dart';
import 'window_fit.dart';
import 'window_route.dart';

/// What floats over the blur in an `AppWindowRoute`: the [heading], the
/// [body] (a window or a deck) and the [footer] (dots and a button),
/// centred on the screen (V2WhatsNew).
///
/// Whether it fits is read from its own layout: when the deck is taller
/// than the screen, the next frame lays it out to fill, and when even that
/// leaves the window too little room
/// ([WindowFit.leastFillingWindow]), the one after lays it out to scroll.
/// A change of text size or screen size starts again from the deck.
///
/// It plays the window's part of Motion 46 with the route: the heading and
/// the footer fade in as the body rises `space-8` × 3 on `ease-settle`;
/// leaving, the body drops `space-8` × 2 as everything fades. Reduce Motion
/// only fades. A swipe down moves the body with the finger and closes it
/// ([onClose]) once flung or dragged past the drop's length.
class WindowFrame extends StatefulWidget {
  const WindowFrame({
    super.key,
    required this.heading,
    required this.body,
    required this.footer,
    required this.onClose,
  });

  final Widget heading;
  final Widget Function(BuildContext context, WindowFit fit) body;
  final Widget Function(BuildContext context, WindowFit fit) footer;
  final VoidCallback onClose;

  @override
  State<WindowFrame> createState() => _WindowFrameState();
}

class _WindowFrameState extends State<WindowFrame>
    with SingleTickerProviderStateMixin {
  /// How far a swipe down has moved the body, in points.
  late final AnimationController _pull = AnimationController.unbounded(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  );

  WindowLayout _layout = WindowLayout.deck;
  WindowLayout _measured = WindowLayout.deck;
  bool _checking = false;
  Size? _screen;
  TextScaler? _scaler;

  static const double _rise = AppSpacing.space8 * 3;
  static const double _drop = AppSpacing.space8 * 2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screen = MediaQuery.sizeOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    if (screen != _screen || scaler != _scaler) {
      _screen = screen;
      _scaler = scaler;
      _layout = WindowLayout.deck;
    }
  }

  /// Runs during layout: keeps the answer, and moves on to [next] only
  /// after the frame.
  void _outgrown(WindowLayout next) {
    _measured = next;
    if (_checking || next.index <= _layout.index) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (mounted && _measured.index > _layout.index) {
        setState(() => _layout = _measured);
      }
    });
  }

  void _pullUpdate(DragUpdateDetails details) {
    _pull.value = (_pull.value + (details.primaryDelta ?? 0)).clamp(
      0.0,
      double.infinity,
    );
  }

  void _pullEnd(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (speed > GestureAmounts.sheetFlingSpeed || _pull.value > _drop) {
      widget.onClose();
    } else {
      _pull.animateTo(
        0,
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
      );
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fit = WindowFit(_layout);
    final deck = _layout == WindowLayout.deck;
    final run = ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    final shown = WindowShown(run);
    final moves = !ReduceMotion.isOn(context);
    Widget faded(Widget child) => FadeTransition(
      opacity: shown,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: fit.inset),
        child: child,
      ),
    );
    final heading = faded(widget.heading);
    final footer = faded(widget.footer(context, fit));
    final body = AnimatedBuilder(
      animation: Listenable.merge([shown, _pull]),
      child: widget.body(context, fit),
      builder: (context, child) {
        final away = 1 - shown.value;
        final moved = moves ? away * (shown.closing ? _drop : _rise) : 0.0;
        return Transform.translate(
          offset: Offset(0, moved + _pull.value),
          child: Opacity(opacity: shown.value, child: child),
        );
      },
    );
    final Widget laid = switch (_layout) {
      WindowLayout.fills => CustomMultiChildLayout(
        delegate: WindowFillsLayout(
          gap: fit.gap,
          onBodyRoom: (room, size) {
            final least = WindowFit.leastFillingWindow(size.width);
            _outgrown(room < least ? WindowLayout.scrolls : _layout);
          },
        ),
        children: [
          LayoutId(id: WindowPart.heading, child: heading),
          LayoutId(id: WindowPart.body, child: body),
          LayoutId(id: WindowPart.footer, child: footer),
        ],
      ),
      WindowLayout.scrolls => SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: fit.gap,
          children: [heading, body, footer],
        ),
      ),
      WindowLayout.deck => LayoutBuilder(
        builder: (context, room) => Center(
          child: MeasuredHeight(
            onHeight: (height) => _outgrown(
              height > room.maxHeight ? WindowLayout.fills : _layout,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: fit.gap,
              children: [heading, body, footer],
            ),
          ),
        ),
      ),
    };
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _pullUpdate,
      onVerticalDragEnd: _pullEnd,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            top: deck ? AppSpacing.space2 : AppSpacing.space1,
            bottom: deck ? AppSpacing.space4 : AppSpacing.space2,
          ),
          child: laid,
        ),
      ),
    );
  }
}
