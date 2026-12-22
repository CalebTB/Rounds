import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A row coming into the thread after it opened (Motion 21): your bubble
/// out of the box, or a friend's message arriving. It rises `space-2`
/// from clear on Settle in `durationFast`, while, with [grows], its room
/// opens from nothing on Settle in `durationBase`, so the thread slides up
/// to make room. Without [grows], as when you are reading further up, it
/// takes its room at once below the view, which keeps its place
/// (`ChatThreadView`).
///
/// An event or date poll card made in the chat rises once its room has
/// begun to open ([risesAfter], `durationFast`), and one the reader made
/// waits until its form has slid away ([startsWhen]), Motion 51 · A card
/// settles into the chat.
///
/// With Reduce Motion on nothing moves or grows: it takes its room at once
/// and fades in over `durationFast`. Text never changes size; it moves and
/// is clipped whole. A row that was there when the thread opened, or
/// [arrives] false, shows as it is. While it rises it is kept even when
/// the thread scrolls it out of view; once it has risen it says so
/// ([onArrived]), so the thread shows it as it is from then on and it
/// never rises in twice.
class ChatArrival extends StatefulWidget {
  const ChatArrival({
    super.key,
    required this.arrives,
    required this.grows,
    required this.child,
    this.risesAfter = Duration.zero,
    this.startsWhen,
    this.onArrived,
  });

  final bool arrives;
  final bool grows;
  final Widget child;

  /// How long its room opens before it rises, a duration token.
  final Duration risesAfter;

  /// Holds its arrival until this is true; null starts at once.
  final ValueListenable<bool>? startsWhen;

  /// Its arrival has finished.
  final VoidCallback? onArrived;

  @override
  State<ChatArrival> createState() => _ChatArrivalState();
}

class _ChatArrivalState extends State<ChatArrival>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => widget.arrives && !_run.isCompleted;

  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase,
    animationBehavior: ReduceMotion.behavior,
  );

  /// The rise and fade: `durationFast` of the run's `durationBase`, after
  /// [ChatArrival.risesAfter], or at once with Reduce Motion on.
  late final Animation<double> _rise = () {
    final from = _still ? Duration.zero : widget.risesAfter;
    return _run.drive(
      CurveTween(
        curve: Interval(
          from.inMicroseconds / AppDurations.durationBase.inMicroseconds,
          (from + AppDurations.durationFast).inMicroseconds /
              AppDurations.durationBase.inMicroseconds,
          curve: AppEasing.easeSettle,
        ),
      ),
    );
  }();

  late final Animation<double> _grow = _run.drive(
    CurveTween(curve: AppEasing.easeSettle),
  );

  bool _still = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = ReduceMotion.isOn(context);
    if (!widget.arrives) {
      _run.value = 1;
      return;
    }
    _held = widget.startsWhen?..addListener(_start);
    _start();
  }

  /// What the arrival waits on, until it starts.
  ValueListenable<bool>? _held;

  void _start() {
    if (!(_held?.value ?? true)) return;
    _held?.removeListener(_start);
    _held = null;
    _run.forward().whenComplete(_arrived);
  }

  /// Risen: no longer kept out of view, and the thread is told.
  void _arrived() {
    if (!mounted) return;
    updateKeepAlive();
    widget.onArrived?.call();
  }

  @override
  void dispose() {
    _held?.removeListener(_start);
    _run.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ChatArrival oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.arrives != widget.arrives) updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // The same widgets whatever runs, so what is inside keeps its state.
    final grows = widget.arrives && widget.grows && !_still;
    return AnimatedBuilder(
      animation: _run,
      child: widget.child,
      builder: (context, child) {
        final opening = grows && !_run.isCompleted;
        return ClipRect(
          clipBehavior: opening ? Clip.hardEdge : Clip.none,
          child: Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: opening ? _grow.value.clamp(0.0, 1.0) : 1,
            // The row keeps the thread's whole width, as it would without.
            child: SizedBox(
              width: double.infinity,
              child: Opacity(
                opacity: _rise.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(
                    0,
                    _still ? 0 : AppSpacing.space2 * (1 - _rise.value),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
