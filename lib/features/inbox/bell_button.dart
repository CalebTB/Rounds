import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/freshness.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/pushes/push_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'bell_motion.dart';
import 'inbox_providers.dart';

/// The bell in Home's top bar (MvpHome): an icon button that opens
/// Notifications inside the Home tab. While rows have come since the list
/// was last opened it carries the coral dot, and its label says how many:
/// "Notifications, 3 new" (TopBar README).
///
/// The count is read when Home shows it, again on Home's pull down, when
/// the app comes back to the front (`freshnessProvider`), on each push
/// that arrives while the app is open, and once Notifications has opened,
/// which clears it.
///
/// A push that arrives rings the bell once and pops the dot on (Motion 9,
/// `BellMotion`); a dot already on stays as it is. The dot shows at once,
/// before the count has read again. Every Sprint 6 push rings: each is
/// something that needs you. When chat comes (Sprint 9), its pushes get the
/// dot only ("The bell rings only for things that need you").
class BellButton extends ConsumerStatefulWidget {
  const BellButton({super.key});

  @override
  ConsumerState<BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends ConsumerState<BellButton>
    with TickerProviderStateMixin {
  late final BellMotion _motion = BellMotion(vsync: this);

  /// A push arrived and the count hasn't read again since.
  bool _heard = false;

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _arrived() {
    final dotShowing =
        _heard || (ref.read(inboxNewCountProvider).value ?? 0) > 0;
    setState(() => _heard = true);
    _motion.ring(still: ReduceMotion.isOn(context), dotShowing: dotShowing);
    ref.invalidate(inboxNewCountProvider);
  }

  void _open() {
    setState(() => _heard = false);
    unawaited(context.push(AppRoutes.notifications));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final read = ref.watch(inboxNewCountProvider);
    final count = read.value ?? 0;
    ref.listen(freshnessProvider, (_, _) {
      ref.invalidate(inboxNewCountProvider);
    });
    ref.listen(pushArrivalsProvider, (_, next) {
      if (next.hasValue) _arrived();
    });
    // The count has read again since the push: it says what is new.
    ref.listen(inboxNewCountProvider, (_, next) {
      if (!next.isLoading && _heard) setState(() => _heard = false);
    });
    final shown = _heard && count == 0 ? 1 : count;
    return AppIconButton(
      icon: AppIcons.bell,
      semanticLabel: shown > 0
          ? strings.inboxBellNew(shown)
          : strings.inboxBell,
      showDot: shown > 0,
      iconMotion: _motion.ringing,
      dotMotion: _motion.popping,
      onPressed: _open,
    );
  }
}
