import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'time_wheel_words.dart';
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
  /// What the wheel shows. A turn changes it, and only the columns
  /// listening to it redraw, not the wheel's frame and bar.
  late final ValueNotifier<TimeOfDay> _showing = ValueNotifier(widget.opening);

  /// The rows, in the phone's language and hours, made once for each.
  TimeWheelWords? _made;
  TimeWheelWords get _words => _made!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).toString();
    final twentyFour = MediaQuery.alwaysUse24HourFormatOf(context);
    final made = _made;
    if (made != null &&
        made.locale == locale &&
        made.twentyFour == twentyFour) {
      return;
    }
    _made = TimeWheelWords(locale: locale, twentyFour: twentyFour);
  }

  @override
  void dispose() {
    _showing.dispose();
    super.dispose();
  }

  void _turned(TimeOfDay turned) {
    if (turned == _showing.value) return;
    _showing.value = turned;
    widget.onChanged(turned);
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
  Widget _column(TimePart part, TimeOfDay showing) {
    final strings = AppLocalizations.of(context);
    final words = _words;
    final twentyFour = words.twentyFour;
    TimeOfDay now() => _showing.value;
    switch (part) {
      case TimePart.hour:
        return WheelColumn(
          label: strings.wheelHourLabel,
          rows: words.hours,
          holds: words.hourHolds,
          selected: twentyFour
              ? showing.hour
              : showing.hour % TimeOfDay.hoursPerPeriod,
          onSelected: (i) {
            final afternoon = now().hour >= TimeOfDay.hoursPerPeriod;
            final periodStart = afternoon ? TimeOfDay.hoursPerPeriod : 0;
            _turned(now().replacing(hour: twentyFour ? i : periodStart + i));
          },
        );
      case TimePart.minute:
        return WheelColumn(
          label: strings.wheelMinuteLabel,
          rows: words.minutes,
          holds: words.minuteHolds,
          selected: showing.minute,
          onSelected: (i) => _turned(now().replacing(minute: i)),
        );
      case TimePart.period:
        return WheelColumn(
          label: strings.wheelPeriodLabel,
          rows: words.periods,
          holds: words.periodHolds,
          selected: showing.hour >= TimeOfDay.hoursPerPeriod ? 1 : 0,
          onSelected: (i) => _turned(
            now().replacing(
              hour:
                  now().hour % TimeOfDay.hoursPerPeriod +
                  i * TimeOfDay.hoursPerPeriod,
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    final order = timeWheelOrder(
      words.locale,
      twentyFourHour: words.twentyFour,
    );
    return WheelPopup(
      bar: WheelBar(
        onPrevious: _leaveFor(widget.onPrevious),
        onNext: _leaveFor(widget.onNext),
        onDone: _done,
      ),
      wheel: WheelColumns(
        columns: [
          for (final part in order)
            ValueListenableBuilder<TimeOfDay>(
              valueListenable: _showing,
              builder: (context, showing, _) => _column(part, showing),
            ),
        ],
      ),
    );
  }
}
