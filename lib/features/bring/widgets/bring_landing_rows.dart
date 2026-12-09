import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The bring list's rows, one under another, [gap] under each, that land
/// and leave in place (Motion 15 · Add to a list, which draws a bring
/// list: "New items grow into place with a mint flash"). A row that
/// wasn't there grows from nothing to its height on `easeGlide` over
/// `durationSlow` as it fades in, pushing the rows under it down, and
/// its ground flashes `mint-tint`, held to 60% and gone by the end
/// ([BringLanding]). A row that has gone folds away the same way back
/// over `durationBase`, without the flash. When the list was at its end,
/// it follows a landing row down so the row stays in sight.
///
/// Each child needs a key of its own, which says which row it is. On the
/// first build every row is simply there: only a change moves anything.
/// The gap under a row grows and folds with it, so nothing jumps.
///
/// With Reduce Motion on nothing grows: a row takes its room at once and
/// fades in over `durationFast`, the fast crossfade, with no flash, and
/// fades out the same way before its room goes. Text is clipped while a
/// row grows, never scaled.
class BringLandingRows extends StatefulWidget {
  const BringLandingRows({
    super.key,
    required this.children,
    this.gap = AppSpacing.space2,
  });

  /// The rows, in order, each keyed.
  final List<Widget> children;

  /// The room under each row.
  final double gap;

  @override
  State<BringLandingRows> createState() => _BringLandingRowsState();
}

class _Row {
  _Row(this.key, this.child, {required this.lands});

  final Key key;
  Widget child;

  /// Whether it grows in, rather than being there from the first build.
  final bool lands;
  bool leaving = false;
}

class _BringLandingRowsState extends State<BringLandingRows> {
  late List<_Row> _rows = [
    for (final child in widget.children) _Row(child.key!, child, lands: false),
  ];

  @override
  void didUpdateWidget(BringLandingRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = {for (final row in _rows) row.key: row};
    final now = <_Row>[];
    for (final child in widget.children) {
      final row = was[child.key!];
      if (row != null && !row.leaving) {
        now.add(row..child = child);
      } else {
        now.add(_Row(child.key!, child, lands: true));
      }
    }
    final kept = {for (final row in now) row.key};
    // A row that has gone stays after the row that was above it while it
    // folds away.
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (kept.contains(row.key)) continue;
      final above = i == 0 ? -1 : now.indexOf(_rows[i - 1]);
      now.insert(above + 1, row..leaving = true);
    }
    _rows = now;
  }

  void _gone(_Row row) {
    if (mounted) setState(() => _rows.remove(row));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final row in _rows)
        _Landing(
          key: row.key,
          lands: row.lands,
          leaving: row.leaving,
          onGone: () => _gone(row),
          child: Padding(
            padding: EdgeInsets.only(bottom: widget.gap),
            child: row.child,
          ),
        ),
    ],
  );
}

/// One row growing in, there, or folding away.
class _Landing extends StatefulWidget {
  const _Landing({
    super.key,
    required this.lands,
    required this.leaving,
    required this.onGone,
    required this.child,
  });

  final bool lands;
  final bool leaving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_Landing> createState() => _LandingState();
}

class _LandingState extends State<_Landing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    value: widget.lands ? 0 : 1,
  );

  /// The flash: 1 while it holds, falling to 0 over the last 40%.
  late final Animation<double> _flash = Tween<double>(begin: 1, end: 0).animate(
    CurvedAnimation(
      parent: _run,
      curve: const Interval(0.6, 1, curve: AppEasing.easeGlide),
    ),
  );

  /// Reduce Motion, read as the run starts.
  bool _reduce = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = ReduceMotion.isOn(context);
    if (_started) return;
    _started = true;
    if (widget.lands) _land();
  }

  @override
  void didUpdateWidget(_Landing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.leaving && !oldWidget.leaving) _leave();
    // Back before it had gone: it grows in again from where it is.
    if (!widget.leaving && oldWidget.leaving) _land();
  }

  void _land() {
    _run.duration = _reduce
        ? AppDurations.durationFast
        : AppDurations.durationSlow;
    _follow();
    _run.forward();
  }

  /// When the list was at its end as this row came, keeps it at its end
  /// while the row grows, so a thing you add stays in sight above the Add
  /// tile. Scrolled up reading, the list stays where it is.
  void _follow() {
    final at = Scrollable.maybeOf(context)?.position;
    if (at == null || !at.hasContentDimensions) return;
    if (at.pixels < at.maxScrollExtent - AppSizes.rowMin) return;
    void keep() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && at.hasPixels) at.jumpTo(at.maxScrollExtent);
    });
    void done(AnimationStatus status) {
      if (status != AnimationStatus.forward) {
        _run
          ..removeListener(keep)
          ..removeStatusListener(done);
        keep();
      }
    }

    _run
      ..addListener(keep)
      ..addStatusListener(done);
  }

  void _leave() {
    _run.reverseDuration = _reduce
        ? AppDurations.durationFast
        : AppDurations.durationBase;
    _run.reverse().whenComplete(() {
      if (mounted && widget.leaving) widget.onGone();
    });
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    child: BringLanding(
      flash: widget.lands && !_reduce ? _flash : null,
      child: widget.child,
    ),
    builder: (context, row) {
      final shown = _reduce
          ? _run.value
          : AppEasing.easeGlide.transform(_run.value);
      return ClipRect(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          heightFactor: _reduce ? 1 : shown,
          child: Opacity(opacity: shown.clamp(0, 1), child: row),
        ),
      );
    },
  );
}

/// How much of the landing's `mint-tint` flash a row under it shows, from
/// 1 down to 0 ([BringLandingRows]); none for a row that was simply there.
/// The row draws it on its own ground, under its words.
class BringLanding extends InheritedWidget {
  const BringLanding({super.key, required this.flash, required super.child});

  final Animation<double>? flash;

  /// The flash over the row at [context], if it is landing.
  static Animation<double>? flashOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BringLanding>()?.flash;

  @override
  bool updateShouldNotify(BringLanding oldWidget) => flash != oldWidget.flash;
}
