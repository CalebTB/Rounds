import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'profile_form.dart';
import 'profile_problem_words.dart';

/// Your avatar beside the first name field (MvpProfile). The avatar shows
/// the typed name's initial on `plum`, as the board draws it.
///
/// The photo is in Sprint 1's "Not yet": no camera badge, and tapping the
/// avatar does nothing.
///
/// The two are lined up on their tops, the field set down so its box is
/// centred on the avatar at the default text size. That way the error line
/// under the field never moves the avatar.
class ProfileNameRow extends StatelessWidget {
  const ProfileNameRow({
    super.key,
    required this.form,
    required this.focusNode,
    required this.onNext,
  });

  final ProfileForm form;
  final FocusNode focusNode;

  /// The keyboard's next key: on to the month.
  final VoidCallback onNext;

  static const double _avatarDrop = AppSizes.fieldMin > AppSizes.avatarLg
      ? (AppSizes.fieldMin - AppSizes.avatarLg) / 2
      : 0;
  static const double _fieldDrop = AppSizes.avatarLg > AppSizes.fieldMin
      ? (AppSizes.avatarLg - AppSizes.fieldMin) / 2
      : 0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limit = form.nameLimit;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space4,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _avatarDrop),
          child: ListenableBuilder(
            listenable: form.name,
            builder: (context, _) => AppAvatar(
              name: form.name.text,
              color: AvatarColor.plum,
              size: AvatarSize.lg,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: _fieldDrop),
            child: AppTextField(
              label: strings.profileFirstNameLabel,
              controller: form.name,
              focusNode: focusNode,
              // The text keyboard, not TextInputType.name: on iPhone that
              // is the name-and-phone pad, which can't capitalise words.
              // The autofill hint is what marks it as a name. Autocorrect
              // is off so an unusual name isn't "fixed".
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.givenName],
              textCapitalization: TextCapitalization.words,
              autocorrect: false,
              maxLength: limit,
              errorText: nameProblemWords(
                strings,
                form.nameProblem,
                max: limit,
              ),
              errorCount: form.nameTries,
              onChanged: (_) => form.nameChanged(),
              onEditingComplete: onNext,
            ),
          ),
        ),
      ],
    );
  }
}
