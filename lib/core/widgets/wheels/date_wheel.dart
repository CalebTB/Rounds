import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../text_field/month_names.dart';
import 'date_wheel_choices.dart';
import 'date_wheel_words.dart';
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
  /// What the wheel shows. A turn changes it, and only the columns
  /// listening to it redraw, not the wheel's frame and bar.
  late final ValueNotifier<PickedDate> _showing = ValueNotifier(
    widget.choices.settle(widget.opening),
  );

  /// The words, in the phone's language, made once for each language.
  late DateWheelWords _words;
  String? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).toString();
    if (locale == _locale) return;
    _locale = locale;
    _words = DateWheelWords(
      locale: locale,
      monthNames: monthNames(context),
      noYear: AppLocalizations.of(context).wheelNoYear,
      years: widget.choices.years,
    );
  }

  @override
  void dispose() {
    _showing.dispose();
    super.dispose();
  }

  /// A column turned to [turned]. The others settle on a day on offer:
  /// the 31st becomes the 30th as the month turns to April.
  void _turned(PickedDate turned) {
    final settled = widget.choices.settle(turned);
    if (settled == _showing.value) return;
    _showing.value = settled;
    widget.onChanged(settled);
  }

  /// Done keeps what shows, turned or not, and closes.
  void _done() {
    widget.onChanged(_showing.value);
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

  /// The column for [part], as [showing] has it.
  Widget _column(DatePart part, PickedDate showing) {
    final strings = AppLocalizations.of(context);
    final choices = widget.choices;
    final words = _words;
    PickedDate now() => _showing.value;
    switch (part) {
      case DatePart.month:
        final months = choices.monthsIn(showing.year);
        return WheelColumn(
          label: strings.wheelMonthLabel,
          rows: words.monthRows(months),
          holds: words.monthHolds,
          selected: months.indexOf(showing.month),
          onSelected: (i) => _turned(
            PickedDate(month: months[i], day: now().day, year: now().year),
          ),
          focused: widget.opensAt == DatePart.month,
        );
      case DatePart.day:
        final days = choices.daysIn(showing.month, showing.year);
        return WheelColumn(
          label: strings.wheelDayLabel,
          rows: words.dayRows(days),
          holds: words.dayHolds,
          selected: days.indexOf(showing.day),
          onSelected: (i) => _turned(
            PickedDate(month: now().month, day: days[i], year: now().year),
          ),
          focused: widget.opensAt == DatePart.day,
        );
      case DatePart.year:
        final years = choices.years;
        return WheelColumn(
          label: strings.wheelYearLabel,
          rows: words.yearRows,
          holds: words.yearHolds,
          selected: years.indexOf(showing.year),
          onSelected: (i) => _turned(
            PickedDate(month: now().month, day: now().day, year: years[i]),
          ),
          focused: widget.opensAt == DatePart.year,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WheelPopup(
      bar: WheelBar(
        onPrevious: _leaveFor(widget.onPrevious),
        onNext: _leaveFor(widget.onNext),
        onDone: _done,
      ),
      wheel: WheelColumns(
        columns: [
          for (final part in dateWheelOrder(_locale!))
            ValueListenableBuilder<PickedDate>(
              valueListenable: _showing,
              builder: (context, showing, _) => _column(part, showing),
            ),
        ],
      ),
    );
  }
}
