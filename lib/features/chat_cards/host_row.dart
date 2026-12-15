import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat_suggest/card_waiting.dart';
import '../chat_suggest/card_waiting_providers.dart';
import '../chat_suggest/host_row_view.dart';
import '../events/event_start.dart';
import '../nudge/nudge_failure.dart';
import 'chat_card_event.dart';

/// Who hasn't answered, on the host's event card (Chat piece 6, Builds 6;
/// V2ChatCardWaiting): their faces, "3 haven't answered", "One push each.
/// Rounds asks politely." and Nudge 3. Only the host sees it, only while
/// someone hasn't answered, and only before the event starts. Piece 5's
/// event card shows it under its answers.
///
/// It reads who is waiting from nudges-1's `event_waiting` once the card
/// says someone hasn't answered, and again whenever the card's count of
/// answers changes. Until that read lands, or if it fails, it shows
/// nothing; it comes in over `durationFast`.
///
/// Nudge sends each of them one answer nudge (`nudge_all` asking for
/// answers only), under the host's one Nudge all a day on the event. Then
/// the row reads "Nudged today" and when it comes back (Motion 32).
class HostRow extends ConsumerStatefulWidget {
  const HostRow({super.key, required this.event, required this.viewerId});

  final ChatCardEvent event;

  /// The signed-in person: the row is for [ChatCardEvent.hostId] alone.
  final String? viewerId;

  /// Whether the row can show for [event] to [viewerId] at [now]: they
  /// host it, it isn't cancelled or still a date poll, it hasn't started,
  /// and the card counts someone who hasn't answered.
  static bool canShow(
    ChatCardEvent event,
    String? viewerId, {
    required DateTime now,
    required PhoneToday today,
  }) {
    if (viewerId == null || viewerId != event.hostId) return false;
    if (event.state != ChatCardState.open) return false;
    if (event.answered >= event.asked) return false;
    return switch (event.start) {
      null => false,
      StartsAt(:final moment) => now.isBefore(moment),
      StartsOn(:final day) => today.day.isBefore(day),
    };
  }

  @override
  ConsumerState<HostRow> createState() => _HostRowState();
}

class _HostRowState extends ConsumerState<HostRow> {
  /// The last list read for this event, kept while a new read, after a
  /// friend answered, is on its way, so the row doesn't blink.
  CardWaiting? _last;
  String? _lastEventId;

  CardWaitingKey get _key =>
      (widget.event.eventId, widget.event.answered, widget.event.asked);

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final clock = ref.watch(clockProvider);
    final zone = ref.watch(phoneTimeZoneProvider);
    final now = clock.now();
    final shows = HostRow.canShow(
      event,
      widget.viewerId,
      now: now,
      today: PhoneToday.of(clock, zone),
    );
    if (_last != null && _lastEventId != event.eventId) _last = null;
    final read = shows ? ref.watch(cardWaitingProvider(_key)).value : null;
    if (read != null) {
      _last = read;
      _lastEventId = event.eventId;
    }
    final waiting = shows ? read ?? _last : null;
    final nudge = ref.watch(cardNudgeProvider(event.eventId));
    final people = waiting?.people ?? const [];
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      child: waiting == null || people.isEmpty
          ? const SizedBox.shrink()
          : HostRowView(
              key: ValueKey(event.eventId),
              people: people,
              sending: nudge.sending,
              nudged: nudge.sent || waiting.backAt(now) != null,
              backAt: nudge.sent ? nudge.backAt : waiting.backAt(now),
              onNudge: () => unawaited(_nudge()),
              onOpen: _openWhoHasnt,
              now: now,
              zone: zone,
            ),
    );
  }

  Future<void> _nudge() async {
    final toasts = ToastHost.maybeOf(context);
    final words = AppLocalizations.of(context);
    final eventId = widget.event.eventId;
    final key = _key;
    final problem = await ref.read(cardNudgeProvider(eventId).notifier).nudge();
    if (problem == null || problem == NudgeProblem.tooSoon) return;
    switch (problem) {
      case NudgeProblem.nothingToNudge:
        if (mounted) ref.invalidate(cardWaitingProvider(key));
        toasts?.show(AppToastMessage.confirm(words.hostRowAllAnswered));
      case NudgeProblem.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            words.hostRowFailed,
            onRetry: () {
              if (mounted) unawaited(_nudge());
            },
          ),
        );
      case _:
        toasts?.show(
          AppToastMessage.problem(
            words.hostRowOutOfDate,
            onRetry: () {
              if (mounted) ref.invalidate(cardWaitingProvider(key));
            },
          ),
        );
    }
  }

  /// Tapping the words opens Who hasn't (nudges-1, Part B). Until that
  /// screen is in `dev`, it opens the event page, where nudges-1 puts its
  /// way in ("Waiting on 4"), in the tab the chat is in. The chat-6 join
  /// points it at Who hasn't once nudges-1 has merged.
  void _openWhoHasnt() {
    final path = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.uri.path;
    final tab = path.startsWith(AppRoutes.events)
        ? AppRoutes.events
        : path.startsWith(AppRoutes.crew)
        ? AppRoutes.crew
        : AppRoutes.home;
    context.go(AppRoutes.eventOn(tab, widget.event.eventId));
  }
}
