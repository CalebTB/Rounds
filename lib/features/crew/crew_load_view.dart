import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// Picks what a crew screen shows for its load (Loading and ErrorState
/// READMEs): the content once there is some, kept through a refresh and a
/// failed one; the loading view while the first load runs; the failed
/// view when it failed, or when it has run for `LoadingTiming.giveUpAfter`
/// ("After 10 seconds of loading, switch to the error state with a way to
/// retry").
///
/// The give-up is timed here, on the screen, so a load that never answers
/// still ends in Try again. Its timer stops when the screen goes.
class CrewLoadView extends StatefulWidget {
  const CrewLoadView({
    super.key,
    required this.hasContent,
    required this.failed,
    required this.working,
    required this.content,
    required this.loading,
    required this.failure,
    required this.onRetry,
  });

  /// True once there is something to show.
  final bool hasContent;

  /// True when the load failed and there is nothing to show.
  final bool failed;

  /// True while a load runs, the first one or a retry.
  final bool working;

  final WidgetBuilder content;
  final WidgetBuilder loading;

  /// The error state, with what its Try again calls. `retrying` is true
  /// while that runs.
  final Widget Function(
    BuildContext context, {
    required VoidCallback onRetry,
    required bool retrying,
  })
  failure;

  /// Loads again.
  final VoidCallback onRetry;

  @override
  State<CrewLoadView> createState() => _CrewLoadViewState();
}

class _CrewLoadViewState extends State<CrewLoadView> {
  Timer? _wait;
  bool _gaveUp = false;

  bool get _waiting => !widget.hasContent && widget.working && !_gaveUp;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(CrewLoadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.working) _gaveUp = false;
    _follow();
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// Starts the give-up wait when a load with nothing to show begins, and
  /// stops it when the load ends.
  void _follow() {
    if (!_waiting) {
      _wait?.cancel();
      _wait = null;
      return;
    }
    _wait ??= Timer(LoadingTiming.giveUpAfter, () {
      _wait = null;
      if (mounted) setState(() => _gaveUp = true);
    });
  }

  void _retry() {
    setState(() => _gaveUp = false);
    widget.onRetry();
    _follow();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hasContent) return widget.content(context);
    if (widget.failed || _gaveUp) {
      return widget.failure(
        context,
        onRetry: _retry,
        retrying: widget.working && !_gaveUp,
      );
    }
    return widget.loading(context);
  }
}
