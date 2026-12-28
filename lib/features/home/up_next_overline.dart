import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_start.dart';

/// UP NEXT over the soonest event's title on Home, and ON NOW once it has
/// started (V2HomeOnNow), until its day is over and it leaves Home. An
/// event with no time is on all its day.
///
/// It changes at the moment the event starts, while Home is open, with the
/// crossfade.
class UpNextOverline extends ConsumerStatefulWidget {
  const UpNextOverline({super.key, required this.start});

  final EventStart start;

  @override
  ConsumerState<UpNextOverline> createState() => _UpNextOverlineState();
}

class _UpNextOverlineState extends ConsumerState<UpNextOverline> {
  /// Waits for the event to start.
  Timer? _starts;

  /// Whether it is on, and otherwise how long until it is, or null for a
  /// day that isn't today: Home reads its plans again as the day turns.
  (bool, Duration?) _on() {
    final clock = ref.watch(clockProvider);
    final today = PhoneToday.of(clock, ref.watch(phoneTimeZoneProvider)).day;
    return switch (widget.start) {
      StartsOn(:final day) => (day == today, null),
      StartsAt(:final moment) => switch (moment.difference(clock.now())) {
        final wait when wait > Duration.zero => (
          false,
          wait < const Duration(days: 1) ? wait : null,
        ),
        _ => (true, null),
      },
    };
  }

  @override
  void dispose() {
    _starts?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final (on, wait) = _on();
    _starts?.cancel();
    _starts = wait == null
        ? null
        : Timer(wait, () {
            if (mounted) setState(() {});
          });
    return TickIn(
      value: on,
      child: Text(
        (on ? strings.eventCoverOnNow : strings.homeUpNext).toUpperCase(),
        style: AppTextStyles.overline.copyWith(color: context.colors.textMuted),
      ),
    );
  }
}
