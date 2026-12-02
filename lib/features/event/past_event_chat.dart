import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_clearing.dart';
import '../chat/chat_providers.dart';
import '../events/event.dart';
import 'event_chat_card.dart';

/// The chat on a past event's page (MvpEventPast), under the stats.
///
/// Once the server has cleared it, the board's note in `footnote` and
/// `text-muted`, `space-1` in from the sides: "The chat was cleared on Oct
/// 24, 7 days after the event. Here's what's kept.", with the year for a
/// day in an earlier year. Until then the chat is still open (build notes,
/// set 5: "After the event it counts down and the chat stays open"), so
/// the note counts down in the same place and words as the chat's own
/// notice ("Chat clears in 5 days", MvpChatAfter), with the Chat card
/// `space-3` under it. No board draws the past page before the clear.
///
/// How many days it keeps comes from `app_config` (`chatLimitsProvider`).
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

  /// The note, the card, or both; null while the chat's settings load.
  Widget? _chat(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(chatLimitsProvider);
    final keepDays = limits.value?.keepDays;
    if (keepDays == null) {
      return limits.hasError ? EventChatCard(eventId: event.id) : null;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        _Note(strings.chatClearsIn(clearing.daysLeft)),
        EventChatCard(eventId: event.id),
      ],
    );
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
