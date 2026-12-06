import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Home's offline banner (MvpHomeOffline): under the top bar, above the
/// large title, "You’re offline" with "Saved at 4:12 PM" at its end, one
/// line as on every tab root (OfflineBanner README). It unfolds while the
/// phone is offline; when the connection returns it says "Back online"
/// while Home loads again, then folds away.
class HomeOfflineBanner extends StatefulWidget {
  const HomeOfflineBanner({super.key, required this.online, this.savedAt});

  final bool online;

  /// When what Home shows was saved, or null when it doesn't know.
  final DateTime? savedAt;

  @override
  State<HomeOfflineBanner> createState() => _HomeOfflineBannerState();
}

class _HomeOfflineBannerState extends State<HomeOfflineBanner> {
  /// Running while "Back online" shows.
  Timer? _backOnline;

  @override
  void didUpdateWidget(HomeOfflineBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.online == widget.online) return;
    _backOnline?.cancel();
    _backOnline = !widget.online
        ? null
        : Timer(OfflineBannerTiming.backOnlineFor, () {
            if (mounted) setState(() => _backOnline = null);
          });
  }

  @override
  void dispose() {
    _backOnline?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Unfold(
      open: !widget.online || _backOnline != null,
      // The board's `space-1` above; below, its margin meets the large
      // title's own `space-1` and the two make one, as CSS margins do.
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space1),
        child: widget.online
            ? const OfflineBanner.backOnline()
            : OfflineBanner.offline(savedAt: widget.savedAt, oneLine: true),
      ),
    );
  }
}
