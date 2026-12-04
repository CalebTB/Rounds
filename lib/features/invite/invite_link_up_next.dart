import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_words.dart';
import 'invite_preview.dart';

/// The group's next plan on the invite (MvpInvite): the coral date tile,
/// "UP NEXT", the title, and "Sat · 5 PM · Jordan's", in the hero card.
/// A plan with a day and no time leaves the time out.
class InviteLinkUpNext extends ConsumerWidget {
  const InviteLinkUpNext({super.key, required this.plan, required this.day});

  final InviteNextEvent plan;

  /// The plan's day on this phone's calendar (`inviteNextDay`).
  final CalendarDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final line = inviteNextLine(
      strings,
      plan,
      day: day,
      zone: zone,
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The tile's day, heard first, as the tile is seen first.
        Semantics(label: eventCardDaySpoken(strings, day)),
        Text(
          strings.invitePreviewUpNext.toUpperCase(),
          style: AppTextStyles.overline.copyWith(color: c.textMuted),
        ),
        OneWordFits(
          plan.title,
          style: AppTextStyles.title2.copyWith(color: c.text),
        ),
        if (line != null)
          Text(line, style: AppTextStyles.callout.copyWith(color: c.textMuted)),
      ],
    );
    return AppCard(
      kind: AppCardKind.hero,
      child: TextAndEnd(
        endLeads: true,
        endMaxShare: null,
        beside: AppSpacing.space3,
        underGap: AppSpacing.space3,
        end: DateTile(
          day: day,
          today: today,
          state: DateTileState.upNext,
          size: DateTileSize.large,
        ),
        text: words,
      ),
    );
  }
}

/// The day [plan] falls on, on this phone's calendar, or null when the
/// server sent neither a time nor a day.
CalendarDay? inviteNextDay(InviteNextEvent plan, PhoneTimeZone zone) {
  final at = plan.startsAt;
  if (at != null) return zone.dayOf(at);
  final on = plan.startsOn;
  return on == null ? null : CalendarDay.of(on);
}

/// "Sat · 5 PM · Jordan's": the weekday, the time on the phone's clock as
/// an event card words it, and the place, each left out when it has none.
String? inviteNextLine(
  AppLocalizations strings,
  InviteNextEvent plan, {
  required CalendarDay day,
  required PhoneTimeZone zone,
  required bool twentyFourHour,
}) {
  final at = plan.startsAt;
  return eventDetailsLine(strings, [
    strings.invitePreviewWeekday(day.toDateTime()),
    if (at != null)
      strings.eventClockTime(
        zone.wallClock(at),
        twentyFourHour: twentyFourHour,
      ),
    plan.place,
  ]);
}
