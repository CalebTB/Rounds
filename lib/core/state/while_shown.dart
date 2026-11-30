import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

/// Keeps [listen] alive while [child] is on screen, and only then: as a
/// screen's live updates subscribe while it shows (Sprint 5, "Counts on
/// Who's coming update live").
///
/// A screen is off screen while another page covers it, or its tab isn't
/// the one showing: Flutter turns its tickers off then (`TickerMode`). It
/// is off screen too while the app isn't the one in front: once the app
/// leaves `resumed`, for the background, the app switcher or a call. Then
/// [listen] is let go, and an `autoDispose` provider behind it ends what
/// it opened. It is taken up again when the screen shows once more, and
/// joining again reads what changed meanwhile.
class WhileShown extends ConsumerStatefulWidget {
  const WhileShown({super.key, required this.listen, required this.child});

  final ProviderListenable<Object?> listen;
  final Widget child;

  @override
  ConsumerState<WhileShown> createState() => _WhileShownState();
}

class _WhileShownState extends ConsumerState<WhileShown>
    with WidgetsBindingObserver {
  bool _inFront = _isInFront(WidgetsBinding.instance.lifecycleState);

  /// Before the phone has said, the app is taken to be in front.
  static bool _isInFront(AppLifecycleState? state) =>
      state == null || state == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final inFront = _isInFront(state);
    if (inFront != _inFront) setState(() => _inFront = inFront);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_inFront && TickerMode.valuesOf(context).enabled) {
      ref.watch(widget.listen);
    }
    return widget.child;
  }
}
