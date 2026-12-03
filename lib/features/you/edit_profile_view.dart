import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../pay_links/pay_links_fields.dart';
import '../profile/birthday_fields.dart';
import '../profile/profile_name_row.dart';
import 'edit_profile_form.dart';
import 'edit_profile_photo.dart';

/// Edit profile's fields in one scroll (MvpYouEdit), `space-3` under the
/// top bar: the photo control beside First name (setup's name row); the
/// birthday, `space-5` under it, with the year optional (setup's
/// `BirthdayFields`); the Birthday reminders switch `space-3` under its
/// line; then "How friends pay you" and the three pay links (setup's
/// `PayLinksFields`), `space-2` apart, with who can see them under them.
///
/// Each part redraws on its own when what it shows changes, as setup's
/// form does: a turn of the date wheel redraws only the birthday.
class EditProfileView extends StatelessWidget {
  const EditProfileView({
    super.key,
    required this.form,
    required this.color,
    required this.nameFocus,
    required this.dayFocus,
    required this.yearFocus,
    required this.birthdayKey,
  });

  final EditProfileForm form;

  /// Your avatar's colour, your place in your group.
  final AvatarColor color;
  final FocusNode nameFocus;
  final FocusNode dayFocus;
  final FocusNode yearFocus;
  final GlobalKey<BirthdayFieldsState> birthdayKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final profile = form.profile;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      child: WheelRoom(
        child: ContentMargins(
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: ListenableBuilder(
                    listenable: profile.nameChanges,
                    builder: (context, _) => ProfileNameRow(
                      form: profile,
                      focusNode: nameFocus,
                      onNext: () async {
                        nameFocus.unfocus();
                        await birthdayKey.currentState?.openMonth();
                      },
                      avatar: EditProfilePhoto(form: form, color: color),
                    ),
                  ),
                ),
                ListenableBuilder(
                  listenable: profile,
                  builder: (context, _) => BirthdayFields(
                    key: birthdayKey,
                    form: profile,
                    dayFocus: dayFocus,
                    yearFocus: yearFocus,
                    headingGap: AppSpacing.space5,
                    onPrevious: nameFocus.requestFocus,
                    onDone: () => FocusManager.instance.primaryFocus?.unfocus(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: ListenableBuilder(
                    listenable: form,
                    builder: (context, _) => AppListGroup(
                      children: [
                        AppListRow(
                          kind: AppListRowKind.setting,
                          title: strings.editProfileRemindersTitle,
                          subtitle: strings.editProfileRemindersDetail,
                          trailing: AppSwitch(
                            value: form.birthdayReminders,
                            onChanged: form.setBirthdayReminders,
                            semanticLabel: strings.editProfileRemindersTitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space5,
                    AppSpacing.space1,
                    AppSpacing.space2,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      strings.youPayHeading.toUpperCase(),
                      style: AppTextStyles.overline.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ),
                ),
                PayLinksFields(form: form.payLinks, gap: AppSpacing.space2),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space4,
                    AppSpacing.space1,
                    AppSpacing.space4,
                    0,
                  ),
                  child: Text(
                    strings.editProfilePayNote,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
