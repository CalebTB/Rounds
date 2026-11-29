import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'birthday_fields.dart';
import 'profile_form.dart';
import 'profile_name_row.dart';

/// Your profile's form (MvpProfile): the heading and its line, the avatar
/// and first name, then the birthday. The screen's `PinnedActionBody`
/// scrolls it, at the board's `space-6` side margins and at most
/// `content-max` wide, so it scrolls instead of clipping at large text
/// sizes and under the keyboard.
///
/// The name row and the birthday each redraw when what they show changes,
/// on their own: a turn of the date wheel redraws only the birthday.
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
    required this.nameKey,
    required this.birthdayKey,
    required this.onNameNext,
    required this.onDone,
  });

  final ProfileForm form;
  final FocusNode nameFocus;
  final FocusNode dayFocus;
  final FocusNode yearFocus;

  /// Where a failed Continue scrolls to, the first one that is wrong. The
  /// birthday's also lets the first name's next key open the month.
  final GlobalKey nameKey;
  final GlobalKey<BirthdayFieldsState> birthdayKey;
  final VoidCallback onNameNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AutofillGroup(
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
          ListenableBuilder(
            listenable: form.nameChanges,
            builder: (context, _) => ProfileNameRow(
              key: nameKey,
              form: form,
              focusNode: nameFocus,
              onNext: onNameNext,
            ),
          ),
          ListenableBuilder(
            listenable: form,
            builder: (context, _) => BirthdayFields(
              key: birthdayKey,
              form: form,
              dayFocus: dayFocus,
              yearFocus: yearFocus,
              // The date wheel's ‹ on iPhone: back to the first name.
              onPrevious: nameFocus.requestFocus,
              onDone: onDone,
            ),
          ),
        ],
      ),
    );
  }
}
