import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'event_form.dart';
import 'event_form_words.dart';
import 'repeat_words.dart';

/// The event's Date, Time and Repeats, three rows in one group (MvpCreate,
/// MvpCreateRepeats): "Pick a day" and "Add a time" until each is set
/// (MvpCreateEmpty). Date and Time open the phone's own pickers; Repeats
/// opens the Repeats sheet, and its value, "Never" until one is picked,
/// ticks as the sheet changes it (Motion 19, "The row behind takes the new
/// value").
///
/// The time is the start only (decision 1), and once set it can be
/// cleared (decision 10): an × takes the chevron's place at the end of its
/// row, as iPhone ends a field with its clear button, and takes the time
/// away, so the event is a day only. No board draws it.
///
/// Under Repeats, in the same group, Cost per person (V2CostCreate,
/// money-1): "About $15" once the host set one, "None" until then; it
/// opens the Cost per person sheet and ticks as the sheet changes it. It
/// is left out with no [onOpenCost], as Make it an event's form, whose
/// server function takes no estimate, has it.
class EventWhenGroup extends ConsumerWidget {
  const EventWhenGroup({
    super.key,
    required this.form,
    required this.onOpenDay,
    required this.onOpenTime,
    required this.onOpenRepeats,
    this.onOpenCost,
    this.wheelRowsKey,
    this.dayRowKey,
    this.timeRowKey,
  });

  final EventForm form;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenTime;
  final VoidCallback onOpenRepeats;

  /// Opens the Cost per person sheet, or null to leave the row out.
  final VoidCallback? onOpenCost;

  /// On the Date and Time rows together, which an iPhone wheel fills and
  /// keeps above itself when both fit (`WheelRoom`).
  final Key? wheelRowsKey;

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
        AppListRowRun(
          key: wheelRowsKey,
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
                        twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(
                          context,
                        ),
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
        ),
        AppListRow(
          kind: AppListRowKind.setting,
          title: strings.eventFormRepeatsLabel,
          trailing: TickIn(
            value: form.repeat,
            child: AppRowValue(strings.repeatValue(form.repeat)),
          ),
          onTap: onOpenRepeats,
        ),
        if (onOpenCost case final openCost?)
          AppListRow(
            kind: AppListRowKind.setting,
            title: strings.eventFormCostLabel,
            trailing: TickIn(
              value: form.costPerHeadCents,
              child: AppRowValue(
                switch (form.costPerHeadCents) {
                  final cents? => strings.eventFormCostValue(
                    strings.amount(cents),
                  ),
                  null => strings.eventFormCostNone,
                },
              ),
            ),
            onTap: openCost,
          ),
      ],
    );
  }
}
