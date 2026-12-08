import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../clock/clock_provider.dart';
import '../config/app_config.dart';
import '../launch/brought_back.dart';

/// Watches the app leave the screen and come back, and calls [onLongAway]
/// when it was away `AppConfig.homeAfter` or more (Caleb, Dec 7; Sprint
/// 16.6): then the app opens on Home in the same group rather than on the
/// screen that was left. Under it, nothing happens here and the app comes
/// back exactly where it was.
///
/// A push tap or a link that brought the app back (`BroughtBack`) wins:
/// the screen it opens is where the app lands. One that lands after the
/// app is back goes where it goes after the reset, so it wins either way.
///
/// It is called the moment the app is back, while Motion 26's plum still
/// covers the screen, so the reset is never seen.
class LongAway extends ConsumerStatefulWidget {
  const LongAway({super.key, required this.onLongAway, required this.child});

  final VoidCallback onLongAway;
  final Widget child;

  @override
  ConsumerState<LongAway> createState() => _LongAwayState();
}

class _LongAwayState extends ConsumerState<LongAway> {
  late final AppLifecycleListener _life;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onHide: _left, onShow: _back);
  }

  void _left() => _leftAt = ref.read(clockProvider).now();

  void _back() {
    final leftAt = _leftAt;
    _leftAt = null;
    if (!mounted || leftAt == null) return;
    final away = ref.read(clockProvider).now().difference(leftAt);
    if (away < AppConfig.homeAfter) return;
    if (ref.read(broughtBackProvider).since(leftAt)) return;
    widget.onLongAway();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
