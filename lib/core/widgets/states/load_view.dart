import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../refresh/app_refresh.dart';

/// Picks what a screen shows for its load (Loading and ErrorState
/// READMEs): the content once there is some, kept through a refresh and a
/// failed one; the loading view while the first load runs; the failed
/// view when it failed, or when it has run for `LoadingTiming.giveUpAfter`
/// ("After 10 seconds of loading, switch to the error state with a way to
/// retry"). An answer that comes after that still shows.
///
/// The give-up is timed here, on the screen, so a load that never answers
/// still ends in Try again, and its timer stops when the screen goes. A
/// pull down gives up after the same wait (`AppRefresh`).
///
/// With [onRefresh], every state can be pulled down (Motion 13): the
/// content loads again and stays while it does; the loading and error
/// states try again, as Try again does.
class LoadView extends StatefulWidget {
  const LoadView({
    super.key,
    required this.hasContent,
    required this.failed,
    required this.working,
    required this.content,
    required this.loading,
    required this.failure,
    required this.onRetry,
    this.onRefresh,
    this.refreshUnder = 0,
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

  /// Loads the content again for a pull down, throwing when that fails.
  /// Null for a screen that isn't pulled down.
  final Future<void> Function()? onRefresh;

  /// As `AppRefresh.under`.
  final double refreshUnder;

  @override
  State<LoadView> createState() => _LoadViewState();
}

class _LoadViewState extends State<LoadView> {
  Timer? _wait;
  bool _gaveUp = false;

  bool get _waiting => !widget.hasContent && widget.working && !_gaveUp;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(LoadView oldWidget) {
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

  Widget _shown(BuildContext context) {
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

  @override
  Widget build(BuildContext context) {
    final shown = _shown(context);
    final refresh = widget.onRefresh;
    if (refresh == null) return shown;
    return AppRefresh(
      onRefresh: widget.hasContent ? refresh : () async => _retry(),
      under: widget.refreshUnder,
      child: shown,
    );
  }
}
