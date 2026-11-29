import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../text_field/month_names.dart';
import 'date_wheel_choices.dart';
import 'picked_date.dart';
import 'wheel_bar.dart';
import 'wheel_column.dart';
import 'wheel_columns.dart';
import 'wheel_order.dart';
import 'wheel_popup.dart';
import 'wheel_route.dart';

/// iPhone: a birthday on the date wheel (Sprint 1, decision 31), one wheel
/// with a column each for the month, the day and the year, in the order
/// the phone's region writes a date.
///
/// The year is optional: the Year column starts with a blank "No year"
/// row, as iPhone's Contacts does, then runs from [firstYear] to
/// [lastYear]. The Day column holds only the days the month has, February
/// 29 only with no year or in a leap year. It opens on the [month], [day]
/// and [year] given, or January, the 1st and no year for any not given yet,
/// with [opensAt] the column that has the focus.
///
/// It reports the birthday as it turns, and again on Done, which keeps
/// what it shows even if it wasn't turned. ‹ and › close it and then call
/// [onPrevious] and [onNext], keeping only what was turned: left unturned,
/// an empty birthday stays empty (Sprint 2, decision 18). With no
/// callback, that arrow is disabled. Completes once it has closed.
///
/// [context] is the field tapped. In a `WheelRoom` the form scrolls it up
/// above the wheel, with [around], the fields the wheel fills together,
/// when they fit.
Future<void> showBirthdayWheel(
  BuildContext context, {
  required int? month,
  required int? day,
  required int? year,
  required int firstYear,
  required int lastYear,
  required ValueChanged<PickedDate> onChanged,
  DatePart? opensAt,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  BuildContext? around,
}) => showWheel(
  context,
  around: around,
  builder: (context) => _DateWheel(
    choices: DateWheelChoices.birthday(
      firstYear: firstYear,
      lastYear: lastYear,
    ),
    opening: PickedDate(month: month ?? 1, day: day ?? 1, year: year),
    opensAt: opensAt,
    onChanged: onChanged,
    onPrevious: onPrevious,
    onNext: onNext,
  ),
);

/// iPhone: an event's day on the date wheel (Sprint 1, decision 31). The
/// year is required, and no day before [today] is offered: the wheel runs
/// from today to the end of the year `ComponentAmounts.eventYearsAhead`
/// after this one. It opens on [day], or today with none yet.
///
/// It reports the day, at midnight, as it turns and on Done; ‹ and › keep
/// only what was turned, and [context] and [around] are kept in view
/// above it, as for [showBirthdayWheel].
Future<void> showEventDayWheel(
  BuildContext context, {
  required DateTime? day,
  required DateTime today,
  required ValueChanged<DateTime> onChanged,
  DatePart? opensAt,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  BuildContext? around,
}) => showWheel(
  context,
  around: around,
  builder: (context) => _DateWheel(
    choices: DateWheelChoices.event(
      today: today,
      yearsAhead: ComponentAmounts.eventYearsAhead,
    ),
    opening: PickedDate.of(day ?? today),
    opensAt: opensAt,
    onChanged: (picked) => onChanged(picked.asDateTime),
    onPrevious: onPrevious,
    onNext: onNext,
  ),
);

class _DateWheel extends StatefulWidget {
  const _DateWheel({
    required this.choices,
    required this.opening,
    required this.opensAt,
    required this.onChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final DateWheelChoices choices;
  final PickedDate opening;
  final DatePart? opensAt;
  final ValueChanged<PickedDate> onChanged;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<_DateWheel> createState() => _DateWheelState();
}

class _DateWheelState extends State<_DateWheel> {
  late PickedDate _showing = widget.choices.settle(widget.opening);

  /// A column turned to [turned]. The others settle on a day on offer:
  /// the 31st becomes the 30th as the month turns to April.
  void _turned(PickedDate turned) {
    final settled = widget.choices.settle(turned);
    if (settled == _showing) return;
    setState(() => _showing = settled);
    widget.onChanged(settled);
  }

  /// Done keeps what shows, turned or not, and closes.
  void _done() {
    widget.onChanged(_showing);
    Navigator.of(context).pop();
  }

  /// ‹ or › closes and moves on. What was turned is already passed on;
  /// a wheel left unturned keeps nothing (Sprint 2, decision 18).
  VoidCallback? _leaveFor(VoidCallback? then) => then == null
      ? null
      : () {
          Navigator.of(context).pop();
          then();
        };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final choices = widget.choices;
    final showing = _showing;
    final names = monthNames(context);
    final dayWords = DateFormat.d(locale);
    final yearWords = DateFormat.y(locale);
    String dayWord(int day) => dayWords.format(DateTime(2000, 1, day));
    String yearWord(int year) => yearWords.format(DateTime(year));

    final months = choices.monthsIn(showing.year);
    final days = choices.daysIn(showing.month, showing.year);
    final years = choices.years;
    final columns = <DatePart, Widget>{
      DatePart.month: WheelColumn(
        label: strings.wheelMonthLabel,
        rows: [for (final month in months) WheelRow(names[month - 1])],
        holds: names,
        selected: months.indexOf(showing.month),
        onSelected: (i) => _turned(
          PickedDate(month: months[i], day: showing.day, year: showing.year),
        ),
        focused: widget.opensAt == DatePart.month,
      ),
      DatePart.day: WheelColumn(
        label: strings.wheelDayLabel,
        rows: [for (final day in days) WheelRow(dayWord(day))],
        holds: [
          for (var day = 1; day <= DateWheelChoices.mostDays; day++)
            dayWord(day),
        ],
        selected: days.indexOf(showing.day),
        onSelected: (i) => _turned(
          PickedDate(month: showing.month, day: days[i], year: showing.year),
        ),
        focused: widget.opensAt == DatePart.day,
      ),
      DatePart.year: WheelColumn(
        label: strings.wheelYearLabel,
        rows: [
          for (final year in years)
            year == null
                ? WheelRow('', said: strings.wheelNoYear)
                : WheelRow(yearWord(year)),
        ],
        holds: [for (final year in years.nonNulls) yearWord(year)],
        selected: years.indexOf(showing.year),
        onSelected: (i) => _turned(
          PickedDate(month: showing.month, day: showing.day, year: years[i]),
        ),
        focused: widget.opensAt == DatePart.year,
      ),
    };
    return WheelPopup(
      bar: WheelBar(
        onPrevious: _leaveFor(widget.onPrevious),
        onNext: _leaveFor(widget.onNext),
        onDone: _done,
      ),
      wheel: WheelColumns(
        columns: [for (final part in dateWheelOrder(locale)) columns[part]!],
      ),
    );
  }
}
