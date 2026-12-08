import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

import 'unfold.dart';

/// `Unfold`, keeping what it showed while it folds away: a section whose
/// last row has gone, such as the Money tab's You owe once it is paid
/// (Motion 6, "the paid row folds away"), folds with that row still in it
/// rather than empty. Opened again, it shows [child] as it is then.
///
/// [openAfter] and [foldAfter] wait first, as `Unfold`'s do.
///
/// With Reduce Motion on it is `Unfold`'s fast crossfade.
class HeldUnfold extends StatefulWidget {
  const HeldUnfold({
    super.key,
    required this.open,
    required this.child,
    this.openAfter = Duration.zero,
    this.foldAfter = Duration.zero,
    this.heightCurve = AppEasing.easeSettle,
  });

  final bool open;
  final Duration openAfter;
  final Duration foldAfter;

  /// The curve the height moves on, as `Unfold`'s.
  final Curve heightCurve;

  /// What it shows while open; while it folds, the last one it showed.
  final Widget child;

  @override
  State<HeldUnfold> createState() => _HeldUnfoldState();
}

class _HeldUnfoldState extends State<HeldUnfold> {
  late Widget _shown = widget.child;

  @override
  void didUpdateWidget(HeldUnfold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open) _shown = widget.child;
  }

  @override
  Widget build(BuildContext context) => Unfold(
    open: widget.open,
    openAfter: widget.openAfter,
    foldAfter: widget.foldAfter,
    heightCurve: widget.heightCurve,
    child: _shown,
  );
}
