import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// Shows nothing for the first `LoadingTiming.quietFor`, then its child
/// (Loading README, "Under 300ms, show nothing. A flash of loader is worse
/// than a short wait.").
///
/// The space stays held while it waits, so nothing moves when the child
/// appears. If the content lands first, the screen swaps it in and the
/// child never shows.
class QuietStart extends StatefulWidget {
  const QuietStart({super.key, required this.child});

  final Widget child;

  @override
  State<QuietStart> createState() => _QuietStartState();
}

class _QuietStartState extends State<QuietStart> {
  late final Timer _wait;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _wait = Timer(LoadingTiming.quietFor, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: _shown,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: widget.child,
    );
  }
}
