import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_clearing.dart';
import '../chat/event_chat_days.dart';
import '../events/event.dart';
import 'event_chat_card.dart';

/// The chat on a past event's page (MvpEventPast), under the stats.
///
/// Once the server has cleared it, the board's note in `footnote` and
/// `text-muted`, `space-1` in from the sides: "The chat was cleared on Oct
/// 24, 7 days after the event. Here's what's kept.", with the year for a
/// day in an earlier year. Until then the chat is still open (build notes,
/// set 5), and the page shows just the Chat card. The countdown ("Chat
/// clears in 5 days", MvpChatAfter) is the chat's own notice, not the
/// page's (Caleb, Dec 2, Sprint 9's phone finding 6, reversing decision
/// 25). No board draws the past page before the clear.
///
/// How many days it keeps, more for a group with Rounds+ (photos-2), comes
/// from `eventChatDaysProvider`, which the chat's own notice asks too.
/// While that loads nothing shows, so the page never shows the card and
/// then takes it away; if it can't be read, the card shows alone, and the
/// chat says what it still holds.
class PastEventChat extends ConsumerWidget {
  const PastEventChat({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = _chat(context, ref);
    return chat == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: chat,
          );
  }

  /// The cleared note or the card; null while the chat's settings load.
  Widget? _chat(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final days = ref.watch(
      eventChatDaysProvider((groupId: event.groupId, endsAt: event.endsAt)),
    );
    final keepDays = days.value?.keepDays;
    if (keepDays == null) {
      return days.hasError ? EventChatCard(eventId: event.id) : null;
    }
    final zone = ref.watch(phoneTimeZoneProvider);
    final clock = ref.watch(clockProvider);
    final today = PhoneToday.of(clock, zone);
    final clearing = ChatClearing.of(
      event,
      keepDays: keepDays,
      today: today,
      now: clock.now(),
      zone: zone,
    );
    if (clearing.cleared) {
      final day = clearing.day.toDateTime();
      return _Note(
        clearing.day.year == today.day.year
            ? strings.pastEventChatCleared(day, keepDays)
            : strings.pastEventChatClearedOfYear(day, keepDays),
      );
    }
    return EventChatCard(eventId: event.id);
  }
}

/// The note's words, `space-1` in from the sides.
class _Note extends StatelessWidget {
  const _Note(this.words);

  final String words;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
      child: Text(
        words,
        style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
      ),
    );
  }
}
