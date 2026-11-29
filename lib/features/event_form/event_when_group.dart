import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_form.dart';
import 'event_form_words.dart';

/// The event's Date and Time, two rows in one group (MvpCreate): "Pick a
/// day" and "Add a time" until each is set (MvpCreateEmpty). Each row
/// opens the phone's own picker.
///
/// The time is the start only (decision 1), and once set it can be
/// cleared (decision 10): an × takes the chevron's place at the end of its
/// row, as iPhone ends a field with its clear button, and takes the time
/// away, so the event is a day only. No board draws it. The Repeats row
/// the boards draw under Time waits for Sprint 5 (Sprint 2's "Not yet").
class EventWhenGroup extends ConsumerWidget {
  const EventWhenGroup({
    super.key,
    required this.form,
    required this.onOpenDay,
    required this.onOpenTime,
    this.dayRowKey,
    this.timeRowKey,
  });

  final EventForm form;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenTime;

  /// On the Date and Time rows, so an iPhone wheel opened from one keeps
  /// that row above it (`WheelRoom`).
  final Key? dayRowKey;
  final Key? timeRowKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    final day = form.day;
    final time = form.time;
    return AppListGroup(
      children: [
        AppListRow(
          key: dayRowKey,
          kind: AppListRowKind.setting,
          title: strings.eventFormDateLabel,
          trailing: AppRowValue(
            day == null
                ? strings.eventFormPickADay
                : eventDayWords(strings, day, thisYear: today.year),
          ),
          onTap: onOpenDay,
        ),
        AppListRow(
          key: timeRowKey,
          kind: AppListRowKind.setting,
          title: strings.eventFormTimeLabel,
          trailing: AppRowValue(
            time == null
                ? strings.eventFormAddATime
                : eventTimeWords(
                    strings,
                    time,
                    twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
                  ),
          ),
          onTap: onOpenTime,
          inPlaceOfChevron: time == null
              ? null
              : AppRowClear(
                  semanticLabel: strings.eventFormClearTime,
                  onTap: form.clearTime,
                ),
        ),
      ],
    );
  }
}
