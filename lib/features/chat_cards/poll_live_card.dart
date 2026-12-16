import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_card_event.dart';
import 'live_card_footer.dart';
import 'live_card_frame.dart';
import 'live_card_words.dart';
import 'poll_live_day.dart';

/// A date poll started in the chat, as its live card (V2ChatCardPoll;
/// Chat piece 5, Builds 2): who started it and when, its name, "Which
/// days work for you? · 7 PM", a row for each day with its date tile, "4
/// of 9 can", and Can and Can't, then "6 of 9 answered" and Open. It shows
/// at most four days, then "and 2 more days"; Open shows them all.
class PollLiveCard extends StatelessWidget {
  const PollLiveCard({
    super.key,
    required this.card,
    required this.maker,
    required this.time,
    required this.zone,
    required this.today,
    required this.hostName,
    required this.onVote,
    required this.onOpen,
  });

  final ChatCardEvent card;

  /// "Dana started a date poll".
  final String maker;
  final String? time;
  final PhoneTimeZone zone;
  final CalendarDay today;

  /// The host's name for "Dana picks the day", or null for the host.
  final String? hostName;
  final void Function(String optionId, bool available) onVote;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    final days = card.days ?? const <ChatCardDay>[];
    final shown = days.take(LiveCardAmounts.daysShown).toList();
    final left = days.length - shown.length;
    return LiveCardFrame(
      icon: AppIcons.calendarDays,
      tile: c.mintTint,
      tileInk: c.mintInk,
      maker: maker,
      time: time,
      title: card.title,
      detail: words.liveCardAsk(card, zone, twentyFourHour: twentyFourHour),
      semanticLabel: words.chatCardPollLabel,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, day) in shown.indexed)
            PollLiveDay(
              key: ValueKey(day.optionId),
              day: day.start.dayIn(zone),
              today: today,
              count: words.pollCanCount(day.can, card.asked),
              mine: day.mine,
              first: i == 0,
              onVote: (available) => onVote(day.optionId, available),
            ),
          if (left > 0)
            Text(
              words.chatCardMoreDays(left),
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
        ],
      ),
      footer: LiveCardFooter(
        words: words.liveCardAnswered(card, hostName: hostName),
        title: card.title,
        onOpen: onOpen,
      ),
    );
  }
}
