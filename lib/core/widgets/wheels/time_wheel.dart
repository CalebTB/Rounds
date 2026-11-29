import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'wheel_bar.dart';
import 'wheel_column.dart';
import 'wheel_columns.dart';
import 'wheel_order.dart';
import 'wheel_popup.dart';
import 'wheel_route.dart';

/// iPhone: a time on the time wheel (Sprint 1, decision 31), one wheel
/// with a column each for the hour, the minute and AM or PM, as the
/// phone's own wheel draws them. On a phone set to 24-hour time the hours
/// run 0 to 23 and there is no AM or PM. The minutes go one at a time.
///
/// It opens on [time] and reports the time as it turns, and again on
/// Done, which keeps what it shows even if it wasn't turned. ‹ and › close
/// it and then call [onPrevious] and [onNext], keeping only what was
/// turned (Sprint 2, decision 18); with none, that arrow is disabled.
/// Completes once it has closed.
///
/// [context] is the field tapped. In a `WheelRoom` the form scrolls it up
/// above the wheel, with [around] when it fits.
Future<void> showTimeWheel(
  BuildContext context, {
  required TimeOfDay time,
  required ValueChanged<TimeOfDay> onChanged,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  BuildContext? around,
}) => showWheel(
  context,
  around: around,
  builder: (context) => _TimeWheel(
    opening: time,
    onChanged: onChanged,
    onPrevious: onPrevious,
    onNext: onNext,
  ),
);

class _TimeWheel extends StatefulWidget {
  const _TimeWheel({
    required this.opening,
    required this.onChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final TimeOfDay opening;
  final ValueChanged<TimeOfDay> onChanged;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<_TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<_TimeWheel> {
  late TimeOfDay _showing = widget.opening;

  void _turned(TimeOfDay turned) {
    if (turned == _showing) return;
    setState(() => _showing = turned);
    widget.onChanged(turned);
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
    final twentyFour = MediaQuery.alwaysUse24HourFormatOf(context);
    final showing = _showing;
    // Any day will do: only the hour and minute are written.
    String words(String pattern, int hour, [int minute = 0]) =>
        DateFormat(pattern, locale).format(DateTime(2000, 1, 1, hour, minute));

    // 24-hour: "00" to "23". 12-hour: "12", "1" to "11", AM or PM apart.
    final hourCount = twentyFour
        ? TimeOfDay.hoursPerDay
        : TimeOfDay.hoursPerPeriod;
    final hours = [
      for (var hour = 0; hour < hourCount; hour++)
        WheelRow(words(twentyFour ? 'HH' : 'h', hour)),
    ];
    final afternoon = showing.hour >= TimeOfDay.hoursPerPeriod;
    final periodStart = afternoon ? TimeOfDay.hoursPerPeriod : 0;
    final minutes = [
      for (var minute = 0; minute < TimeOfDay.minutesPerHour; minute++)
        WheelRow(words('mm', 0, minute)),
    ];
    final periods = [
      WheelRow(words('a', 0)),
      WheelRow(words('a', TimeOfDay.hoursPerPeriod)),
    ];
    final columns = <TimePart, Widget>{
      TimePart.hour: WheelColumn(
        label: strings.wheelHourLabel,
        rows: hours,
        holds: [for (final row in hours) row.shown],
        selected: twentyFour
            ? showing.hour
            : showing.hour % TimeOfDay.hoursPerPeriod,
        onSelected: (i) =>
            _turned(showing.replacing(hour: twentyFour ? i : periodStart + i)),
      ),
      TimePart.minute: WheelColumn(
        label: strings.wheelMinuteLabel,
        rows: minutes,
        holds: [for (final row in minutes) row.shown],
        selected: showing.minute,
        onSelected: (i) => _turned(showing.replacing(minute: i)),
      ),
      TimePart.period: WheelColumn(
        label: strings.wheelPeriodLabel,
        rows: periods,
        holds: [for (final row in periods) row.shown],
        selected: afternoon ? 1 : 0,
        onSelected: (i) => _turned(
          showing.replacing(
            hour:
                showing.hour % TimeOfDay.hoursPerPeriod +
                i * TimeOfDay.hoursPerPeriod,
          ),
        ),
      ),
    };
    final order = timeWheelOrder(locale, twentyFourHour: twentyFour);
    return WheelPopup(
      bar: WheelBar(
        onPrevious: _leaveFor(widget.onPrevious),
        onNext: _leaveFor(widget.onNext),
        onDone: _done,
      ),
      wheel: WheelColumns(columns: [for (final part in order) columns[part]!]),
    );
  }
}
