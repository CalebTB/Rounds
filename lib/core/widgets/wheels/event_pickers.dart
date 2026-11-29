import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'date_wheel.dart';
import 'time_wheel.dart';
import 'wheel_platform.dart';
import 'wheel_popup.dart';

/// An event's day, on the phone's own picker (Sprint 1, decision 31): the
/// date wheel on iPhone, Material's date picker on Android. A form calls
/// this and never asks which phone it is on.
///
/// [today] is the day the phone's calendar shows now (only its date is
/// read), such as `PhoneToday.day`'s. No day before it is offered, and
/// none past the end of the year `ComponentAmounts.eventYearsAhead` after
/// this one. It opens on [day], or today with none yet, and passes each
/// day picked, at midnight, to [onChanged]: on iPhone as the wheel turns,
/// on Android once the picker's OK is tapped.
///
/// [onPrevious] and [onNext] are the wheel's ‹ and ›, for the form's
/// previous and next field; left unturned, the wheel keeps nothing new
/// (Sprint 2, decision 18). Android's picker has neither.
///
/// Give it the field's own [context]: in a `WheelRoom` the form scrolls
/// that field, or [around] when it fits, up above the wheel. Android's
/// picker text stops growing at
/// `ComponentAmounts.androidDatePickerTextScaleMax` (Sprint 2, decisions
/// 17 and 21).
/// Completes once the picker has closed.
Future<void> pickEventDay(
  BuildContext context, {
  required DateTime? day,
  required DateTime today,
  required ValueChanged<DateTime> onChanged,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  BuildContext? around,
}) async {
  final first = DateUtils.dateOnly(today);
  if (usesWheels(context)) {
    return showEventDayWheel(
      context,
      day: day,
      today: first,
      onChanged: onChanged,
      onPrevious: onPrevious,
      onNext: onNext,
      around: around,
    );
  }
  final last = DateTime(
    first.year + ComponentAmounts.eventYearsAhead,
    DateTime.december,
    31,
  );
  final opening = day == null ? first : DateUtils.dateOnly(day);
  final picked = await showDatePicker(
    context: context,
    initialDate: opening.isBefore(first)
        ? first
        : opening.isAfter(last)
        ? last
        : opening,
    firstDate: first,
    lastDate: last,
    currentDate: first,
    builder: _cappedDay,
  );
  if (picked != null) onChanged(picked);
}

/// An event's time, on the phone's own picker (Sprint 1, decision 31): the
/// time wheel on iPhone, Material's time picker on Android. Both follow
/// the phone's 12- or 24-hour setting. A form calls this and never asks
/// which phone it is on.
///
/// It opens on [time], or with none yet on [now], the phone's clock now,
/// as the phone's own pickers do, and passes each time picked to
/// [onChanged]: on iPhone as the wheel turns, on Android once the picker's
/// OK is tapped.
///
/// [onPrevious], [onNext], [context] and [around] are as for
/// [pickEventDay]. Android's picker text stops growing at the wheels' cap
/// (Sprint 2, decision 17). Completes once the picker has closed.
Future<void> pickEventTime(
  BuildContext context, {
  required TimeOfDay? time,
  required TimeOfDay now,
  required ValueChanged<TimeOfDay> onChanged,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  BuildContext? around,
}) async {
  final opening = time ?? now;
  if (usesWheels(context)) {
    return showTimeWheel(
      context,
      time: opening,
      onChanged: onChanged,
      onPrevious: onPrevious,
      onNext: onNext,
      around: around,
    );
  }
  final picked = await showTimePicker(
    context: context,
    initialTime: opening,
    builder: _capped,
  );
  if (picked != null) onChanged(picked);
}

/// Android's own pickers, their text grown no further than the wheels'
/// (Sprint 2, decision 17): past it Material's pickers break words and
/// overflow on a small phone.
Widget _capped(BuildContext context, Widget? picker) => MediaQuery(
  data: MediaQuery.of(context).copyWith(textScaler: wheelTextScaler(context)),
  child: picker!,
);

/// Android's date picker, its text grown no further than
/// `ComponentAmounts.androidDatePickerTextScaleMax` (Sprint 2, decision
/// 21), so the calendar's month holds "December 2026" on the smallest
/// phone. Its header, the day picked, is in `title2`: Material draws it in
/// the theme's `headlineLarge`, which is `largeTitle` here, and "Wed, Dec
/// 30" is wider than the smallest phone's dialog.
Widget _cappedDay(BuildContext context, Widget? picker) {
  final theme = Theme.of(context);
  final media = MediaQuery.of(context);
  return Theme(
    data: theme.copyWith(
      datePickerTheme: theme.datePickerTheme.copyWith(
        headerHeadlineStyle: AppTextStyles.title2,
      ),
    ),
    child: MediaQuery(
      data: media.copyWith(
        textScaler: media.textScaler.clamp(
          maxScaleFactor: ComponentAmounts.androidDatePickerTextScaleMax,
        ),
      ),
      child: picker!,
    ),
  );
}
