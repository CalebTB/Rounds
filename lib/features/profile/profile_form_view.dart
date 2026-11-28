import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'birthday_fields.dart';
import 'profile_form.dart';
import 'profile_name_row.dart';

/// Your profile's scrolling part (MvpProfile): the heading and its line,
/// the avatar and first name, then the birthday. It scrolls instead of
/// clipping at large text sizes and under the keyboard, with the screen's
/// `space-6` side margins, and stops at `content-max` on a wide screen.
///
/// No Birthday reminders switch (decision 6) and no photo (Sprint 1's
/// "Not yet").
class ProfileFormView extends StatelessWidget {
  const ProfileFormView({
    super.key,
    required this.form,
    required this.nameFocus,
    required this.dayFocus,
    required this.yearFocus,
    required this.monthKey,
    required this.nameKey,
    required this.birthdayKey,
    required this.onNameNext,
    required this.onDone,
  });

  final ProfileForm form;
  final FocusNode nameFocus;
  final FocusNode dayFocus;
  final FocusNode yearFocus;
  final GlobalKey<AppMonthFieldState> monthKey;

  /// Where a failed Continue scrolls to, the first one that is wrong.
  final GlobalKey nameKey;
  final GlobalKey birthdayKey;
  final VoidCallback onNameNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space6,
        AppSpacing.space3,
        AppSpacing.space6,
        AppSpacing.space6,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    strings.profileTitle,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.space2,
                    bottom: AppSpacing.space6,
                  ),
                  child: Text(
                    strings.profileNote,
                    style: AppTextStyles.body.copyWith(color: c.textMuted),
                  ),
                ),
                ProfileNameRow(
                  key: nameKey,
                  form: form,
                  focusNode: nameFocus,
                  onNext: onNameNext,
                ),
                BirthdayFields(
                  key: birthdayKey,
                  form: form,
                  monthKey: monthKey,
                  dayFocus: dayFocus,
                  yearFocus: yearFocus,
                  onDone: onDone,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
