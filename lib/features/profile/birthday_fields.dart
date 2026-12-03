import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'birthday_wheel_row.dart';
import 'field_row.dart';
import 'profile_checks.dart';
import 'profile_form.dart';
import 'profile_problem_words.dart';

/// The birthday on MvpProfile: the overline, then Month, Day and Year
/// side by side, and one line under all three. It holds the year's note,
/// or, when something is wrong, what is wrong.
///
/// On iPhone the three are picked on the date wheel (decision 31,
/// `BirthdayWheelRow`). On Android the month picks from the twelve and the
/// day and year are typed on the number pad (decisions 5 and 23).
///
/// A field that is wrong gets the `danger` ring, and the three shake
/// together as one entry when the line appears and on each failed
/// Continue (Motion 15). The line moving on to the next problem as one is
/// fixed doesn't shake them.
class BirthdayFields extends StatefulWidget {
  const BirthdayFields({
    super.key,
    required this.form,
    required this.dayFocus,
    required this.yearFocus,
    required this.onPrevious,
    required this.onDone,
    this.headingGap = AppSpacing.space6,
  });

  final ProfileForm form;

  /// Above the "Birthday" heading: `space-6` in setup (MvpProfile),
  /// `space-5` in Edit profile (MvpYouEdit).
  final double headingGap;
  final FocusNode dayFocus;
  final FocusNode yearFocus;

  /// iPhone: the date wheel's ‹, back to the first name.
  final VoidCallback onPrevious;

  /// Android: the year's done key, Continue.
  final VoidCallback onDone;

  @override
  State<BirthdayFields> createState() => BirthdayFieldsState();
}

/// Reach it with a `GlobalKey<BirthdayFieldsState>` to [openMonth] from
/// the first name's next key.
class BirthdayFieldsState extends State<BirthdayFields> {
  final _month = GlobalKey<AppMonthFieldState>();
  final _wheel = GlobalKey<BirthdayWheelRowState>();

  /// The first name's next key. On iPhone, the date wheel at Month; on
  /// Android the month list, then the day. Completes once the month is
  /// picked or the list closed.
  Future<void> openMonth() async {
    if (usesWheels(context)) {
      await _wheel.currentState?.open(DatePart.month);
      return;
    }
    await _month.currentState?.open();
    if (mounted && widget.form.month != null) widget.dayFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final form = widget.form;
    final month = form.month;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.space1,
            widget.headingGap,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            child: Text(
              strings.profileBirthdayHeading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        AppFieldGroup(
          errorText: birthdayProblemWords(
            strings,
            form.birthdayProblem,
            month: month,
            monthName: month == null ? null : monthNames(context)[month - 1],
            year: form.typedYear,
            latestYear: form.latestYear,
          ),
          errorCount: form.birthdayTries,
          helperText: strings.profileYearNote,
          fields: usesWheels(context)
              ? BirthdayWheelRow(
                  key: _wheel,
                  form: form,
                  onPrevious: widget.onPrevious,
                )
              : _TypedRow(
                  form: form,
                  monthKey: _month,
                  dayFocus: widget.dayFocus,
                  yearFocus: widget.yearFocus,
                  onDone: widget.onDone,
                ),
        ),
      ],
    );
  }
}

/// Android: the month from the menu, the day and the year typed.
class _TypedRow extends StatelessWidget {
  const _TypedRow({
    required this.form,
    required this.monthKey,
    required this.dayFocus,
    required this.yearFocus,
    required this.onDone,
  });

  final ProfileForm form;
  final GlobalKey<AppMonthFieldState> monthKey;
  final FocusNode dayFocus;
  final FocusNode yearFocus;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return FieldRow(
      weights: ComponentAmounts.birthdayColumns,
      gap: AppSpacing.space2,
      children: [
        AppMonthField(
          key: monthKey,
          label: strings.profileMonthLabel,
          month: form.month,
          onChanged: form.pickMonth,
          errorRing: form.monthMarked,
        ),
        AppTextField(
          label: strings.profileDayLabel,
          controller: form.day,
          focusNode: dayFocus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.birthdayDay],
          inputFormatters: digits,
          maxLength: BirthdayRules.dayDigits,
          errorRing: form.dayMarked,
          onChanged: (_) => form.dayChanged(),
          onEditingComplete: yearFocus.requestFocus,
        ),
        AppTextField(
          label: strings.profileYearLabel,
          controller: form.year,
          focusNode: yearFocus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.birthdayYear],
          inputFormatters: digits,
          maxLength: BirthdayRules.yearDigits,
          errorRing: form.yearMarked,
          onChanged: (_) => form.yearChanged(),
          onSubmitted: (_) => onDone(),
        ),
      ],
    );
  }
}
