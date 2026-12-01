import 'package:material_ui/material_ui.dart';

/// Calls [onShownAgain] each time [child] comes back on screen after it
/// was off: another page covered it, its tab wasn't the one showing, or the
/// app was in the background (as `WhileShown` reads it). Not when it first
/// shows. A date poll's page reads its votes again then, since votes
/// aren't live (Sprint 7, decision 7).
///
/// With [onShownAgain] null it does nothing, so a page can keep it in
/// place whether or not it is a poll.
class PollShownAgain extends StatefulWidget {
  const PollShownAgain({
    super.key,
    required this.onShownAgain,
    required this.child,
  });

  final VoidCallback? onShownAgain;
  final Widget child;

  @override
  State<PollShownAgain> createState() => _PollShownAgainState();
}

class _PollShownAgainState extends State<PollShownAgain>
    with WidgetsBindingObserver {
  bool _inFront = _isInFront(WidgetsBinding.instance.lifecycleState);
  bool? _shown;

  /// Before the phone has said, the app is taken to be in front.
  static bool _isInFront(AppLifecycleState? state) =>
      state == null || state == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inFront = _isInFront(state);
    _check();
  }

  void _check() {
    if (!mounted) return;
    final shown = _inFront && TickerMode.valuesOf(context).enabled;
    final was = _shown;
    _shown = shown;
    final call = widget.onShownAgain;
    if (was == false && shown && call != null) {
      // After this frame: it reads providers again, which can't change
      // while the page builds.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) call();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
