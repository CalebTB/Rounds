import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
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
/// under the field never moves the avatar. Once a word of the field's
/// label or its error would not fit beside the avatar, at large text on a
/// small phone, the avatar goes over the field instead, `space-4` above its
/// box (`TextAndEnd`), as the group card's tile goes over its words. The
/// name typed doesn't count: it scrolls sideways in its box, so what is
/// typed never moves the field. The error line going away can: after a
/// refused name at the largest text, the first letter typed clears it.
class ProfileNameRow extends StatelessWidget {
  const ProfileNameRow({
    super.key,
    required this.form,
    required this.focusNode,
    required this.onNext,
    this.avatar,
  });

  final ProfileForm form;
  final FocusNode focusNode;

  /// The keyboard's next key: on to the month.
  final VoidCallback onNext;

  /// In place of the initial on `plum`, as Edit profile's photo control;
  /// `avatar-lg` too. Null for setup's, which follows the name as typed.
  final Widget? avatar;

  static const double _avatarDrop = AppSizes.fieldMin > AppSizes.avatarLg
      ? (AppSizes.fieldMin - AppSizes.avatarLg) / 2
      : 0;
  static const double _fieldDrop = AppSizes.avatarLg > AppSizes.fieldMin
      ? (AppSizes.avatarLg - AppSizes.fieldMin) / 2
      : 0;

  /// Over the field, the avatar is `space-4` above the field's box: the
  /// field's drop is part of that.
  static const double _overGap = AppSpacing.space4 - _fieldDrop;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limit = form.nameLimit;
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      topAligned: true,
      beside: AppSpacing.space4,
      underGap: _overGap,
      end: Padding(
        padding: const EdgeInsets.only(top: _avatarDrop),
        child:
            avatar ??
            ListenableBuilder(
              listenable: form.name,
              builder: (context, _) => Consumer(
                builder: (context, ref, _) => AppAvatar(
                  name: form.name.text,
                  color: AvatarColor.plum,
                  personId: ref.watch(currentPersonProvider)?.id,
                  size: AvatarSize.lg,
                ),
              ),
            ),
      ),
      text: Padding(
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
          errorText: nameProblemWords(strings, form.nameProblem, max: limit),
          errorCount: form.nameTries,
          onChanged: (_) => form.nameChanged(),
          onEditingComplete: onNext,
          valueMovesLayout: false,
        ),
      ),
    );
  }
}
