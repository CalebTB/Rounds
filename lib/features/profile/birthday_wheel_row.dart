import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'field_row.dart';
import 'profile_checks.dart';
import 'profile_form.dart';

/// iPhone: the birthday's Month, Day and Year, three fields as MvpProfile
/// draws them, none of them typed in (decision 31). Tapping any one opens
/// the date wheel at its column, and the three fill in as it turns. While
/// the wheel is open the three are ringed in `plum`, as one entry, and the
/// screen's `WheelRoom` scrolls them up above it: all three when they fit,
/// or else the one tapped.
///
/// The wheel offers only real birthdays: the days the month has, February
/// 29 with no year or a leap year, and the years from
/// `BirthdayRules.earliestYear` to this year, after "No year".
class BirthdayWheelRow extends StatefulWidget {
  const BirthdayWheelRow({
    super.key,
    required this.form,
    required this.onPrevious,
  });

  final ProfileForm form;

  /// The wheel's ‹: back to the first name. There is no field after the
  /// birthday, so its › is disabled.
  final VoidCallback onPrevious;

  @override
  State<BirthdayWheelRow> createState() => BirthdayWheelRowState();
}

/// Reach it with a `GlobalKey<BirthdayWheelRowState>` to [open] the wheel
/// from the first name's next key.
class BirthdayWheelRowState extends State<BirthdayWheelRow> {
  bool _open = false;
  final _fields = {for (final part in DatePart.values) part: GlobalKey()};

  /// Opens the date wheel with [part] focused. Completes once it has
  /// closed.
  Future<void> open(DatePart part) async {
    if (_open) return;
    // Nothing here is typed: the keyboard goes down for the wheel.
    FocusManager.instance.primaryFocus?.unfocus();
    final form = widget.form;
    setState(() => _open = true);
    await showBirthdayWheel(
      _fields[part]!.currentContext ?? context,
      around: context,
      month: form.month,
      day: form.dayNumber,
      year: form.typedYear,
      firstYear: BirthdayRules.earliestYear,
      lastYear: form.latestYear,
      opensAt: part,
      onChanged: (picked) => form.pickBirthday(
        month: picked.month,
        day: picked.day,
        year: picked.year,
      ),
      onPrevious: widget.onPrevious,
    );
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final form = widget.form;
    final month = form.month;
    String? shown(String text) => text.isEmpty ? null : text;
    return FieldRow(
      weights: ComponentAmounts.birthdayColumns,
      gap: AppSpacing.space2,
      children: [
        AppPickerField(
          key: _fields[DatePart.month],
          label: strings.profileMonthLabel,
          value: month == null ? null : monthNames(context)[month - 1],
          open: _open,
          errorRing: form.monthMarked,
          onTap: () => open(DatePart.month),
        ),
        AppPickerField(
          key: _fields[DatePart.day],
          label: strings.profileDayLabel,
          value: shown(form.day.text),
          open: _open,
          errorRing: form.dayMarked,
          onTap: () => open(DatePart.day),
        ),
        AppPickerField(
          key: _fields[DatePart.year],
          label: strings.profileYearLabel,
          value: shown(form.year.text),
          open: _open,
          errorRing: form.yearMarked,
          onTap: () => open(DatePart.year),
        ),
      ],
    );
  }
}
