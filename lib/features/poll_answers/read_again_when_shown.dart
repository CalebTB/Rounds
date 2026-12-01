import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/freshness.dart';

/// Calls [onShown] each time [child] shows again: once it has opened over
/// a page that already had what it reads, when its tab is picked again,
/// and when the app comes back to the front (`freshnessProvider`).
///
/// Votes aren't live (Sprint 7, decision 12), so Everyone's answers reads
/// them again whenever it shows, as well as on a pull down: a vote just
/// given on the poll's page, or on a friend's phone meanwhile, shows.
class ReadAgainWhenShown extends ConsumerStatefulWidget {
  const ReadAgainWhenShown({
    super.key,
    required this.onShown,
    required this.child,
  });

  final VoidCallback onShown;
  final Widget child;

  @override
  ConsumerState<ReadAgainWhenShown> createState() => _ReadAgainWhenShownState();
}

class _ReadAgainWhenShownState extends ConsumerState<ReadAgainWhenShown> {
  bool? _shown;

  @override
  void initState() {
    super.initState();
    // After the first frame, so what it reads isn't changed while the tree
    // builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    final was = _shown;
    _shown = shown;
    if (was == false && shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onShown();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(freshnessProvider, (_, _) => widget.onShown());
    return widget.child;
  }
}
