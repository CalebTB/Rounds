import 'package:flutter/widgets.dart';

import 'reduce_motion.dart';

/// Flutter's `AnimatedSwitcher`, keeping its length with the phone's own
/// Reduce Motion on (Sprint 2, decision 24, `ReduceMotion.behavior`).
///
/// When [child] becomes a different widget (another type or key), the old
/// one goes out and the new one comes in, each through [transitionBuilder]
/// (a fade unless told otherwise) over [duration], in on [switchInCurve]
/// and out on [switchOutCurve]. [layoutBuilder] places them, the one
/// coming in on top (a centred stack unless told otherwise). A child that
/// comes back while still going out turns round where it is.
class KeptSwitcher extends StatefulWidget {
  const KeptSwitcher({
    super.key,
    required this.child,
    required this.duration,
    required this.switchInCurve,
    required this.switchOutCurve,
    this.transitionBuilder = AnimatedSwitcher.defaultTransitionBuilder,
    this.layoutBuilder = AnimatedSwitcher.defaultLayoutBuilder,
  });

  final Widget? child;
  final Duration duration;
  final Curve switchInCurve;
  final Curve switchOutCurve;
  final AnimatedSwitcherTransitionBuilder transitionBuilder;
  final AnimatedSwitcherLayoutBuilder layoutBuilder;

  @override
  State<KeptSwitcher> createState() => _KeptSwitcherState();
}

/// A child going in or out, with its own run.
class _Entry {
  _Entry({
    required this.child,
    required this.controller,
    required this.animation,
    required this.transition,
  });

  Widget child;
  final AnimationController controller;
  final CurvedAnimation animation;
  Widget transition;

  void dispose() {
    animation.dispose();
    controller.dispose();
  }
}

class _KeptSwitcherState extends State<KeptSwitcher>
    with TickerProviderStateMixin {
  _Entry? _current;
  final _outgoing = <_Entry>[];
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _enter(animate: false);
  }

  @override
  void didUpdateWidget(KeptSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = _current;
    final child = widget.child;
    final same =
        current != null &&
        child != null &&
        Widget.canUpdate(child, current.child);
    if (same) {
      current.child = child;
      _rebuildTransition(current);
    } else if (child != null && _comeBack(child)) {
      // Taken back from those going out.
    } else if (current != null || child != null) {
      _count++;
      _enter(animate: true);
    }
    if (widget.transitionBuilder != oldWidget.transitionBuilder) {
      _outgoing.forEach(_rebuildTransition);
    }
  }

  void _enter({required bool animate}) {
    final leaving = _current;
    if (leaving != null) {
      _outgoing.add(leaving);
      leaving.controller.reverse();
      _current = null;
    }
    final child = widget.child;
    if (child == null) return;
    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      animationBehavior: ReduceMotion.behavior,
    );
    final animation = CurvedAnimation(
      parent: controller,
      curve: widget.switchInCurve,
      reverseCurve: widget.switchOutCurve,
    );
    final entry = _Entry(
      child: child,
      controller: controller,
      animation: animation,
      transition: KeyedSubtree.wrap(
        widget.transitionBuilder(child, animation),
        _count,
      ),
    );
    animation.addStatusListener((status) {
      if (!status.isDismissed || !_outgoing.contains(entry)) return;
      setState(() => _outgoing.remove(entry));
      entry.dispose();
    });
    _current = entry;
    if (animate) {
      controller.forward();
    } else {
      controller.value = 1;
    }
  }

  /// When [child] is one still going out, as when the child changes and
  /// changes back within [KeptSwitcher.duration], that one turns round and
  /// comes back in from where it had got to, and the current one goes out.
  /// A second copy coming in beside it would share its key.
  bool _comeBack(Widget child) {
    final back = _outgoing
        .where((entry) => Widget.canUpdate(child, entry.child))
        .lastOrNull;
    if (back == null) return false;
    final leaving = _current;
    if (leaving != null) {
      _outgoing.add(leaving);
      leaving.controller.reverse();
    }
    _outgoing.remove(back);
    back.child = child;
    _rebuildTransition(back);
    _current = back;
    back.controller.forward();
    return true;
  }

  void _rebuildTransition(_Entry entry) {
    entry.transition = KeyedSubtree(
      key: entry.transition.key,
      child: widget.transitionBuilder(entry.child, entry.animation),
    );
  }

  @override
  void dispose() {
    _current?.dispose();
    for (final entry in _outgoing) {
      entry.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.layoutBuilder(
    _current?.transition,
    [for (final entry in _outgoing) entry.transition],
  );
}
