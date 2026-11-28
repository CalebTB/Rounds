import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'field_row.dart';
import 'profile_checks.dart';
import 'profile_form.dart';
import 'profile_problem_words.dart';

/// The birthday on MvpProfile: the overline, then Month, Day and Year
/// side by side, and one line under all three. It holds the year's note,
/// or, when something is wrong, what is wrong (decision 5: the month picks
/// from the twelve, the day and year are typed on the number pad).
///
/// A field that is wrong gets the `danger` ring, and the three shake
/// together as one entry when the line appears and on each failed
/// Continue (Motion 15). The line moving on to the next problem as one is
/// fixed doesn't shake them.
class BirthdayFields extends StatelessWidget {
  const BirthdayFields({
    super.key,
    required this.form,
    required this.monthKey,
    required this.dayFocus,
    required this.yearFocus,
    required this.onDone,
  });

  final ProfileForm form;

  /// Lets the first name's next key open the month list.
  final GlobalKey<AppMonthFieldState> monthKey;
  final FocusNode dayFocus;
  final FocusNode yearFocus;

  /// The year's done key: Continue.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final month = form.month;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space6,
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
          fields: FieldRow(
            weights: ComponentAmounts.birthdayColumns,
            gap: AppSpacing.space2,
            children: [
              AppMonthField(
                key: monthKey,
                label: strings.profileMonthLabel,
                month: month,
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
          ),
        ),
      ],
    );
  }
}
