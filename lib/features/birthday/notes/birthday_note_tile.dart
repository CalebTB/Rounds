import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'birthday_note_look.dart';

/// One note on a birthday card, as V2BdayCard draws it: a tinted card,
/// `radius-md` with `shadow-control` and `space-3` inside, turned by its
/// [look] (`tilt-sm` to `tilt-lg`); the words in `callout`, then the
/// author's `avatar-xs` face and name in `label`, `space-2` apart, all in
/// the tint's ink. Signing (Part C) and the card (Part D) both draw it.
///
/// The turn moves only how it is painted, never its size or its text's
/// (Builds 22), and it takes the room it would unturned. A screen reader
/// hears "Jordan: Happy birthday, P. Cake's on us." (Builds 23).
class BirthdayNoteTile extends StatelessWidget {
  const BirthdayNoteTile({
    super.key,
    required this.note,
    this.look,
    this.shownName,
  });

  final BirthdayNote note;

  /// The name under the words, and the one a screen reader hears, in
  /// place of the author's: "You" on your own note while signing
  /// (V2BdayCardSigned). The face keeps the author's initial.
  final String? shownName;

  /// Its look; by default the author's own (`BirthdayNoteLook.forAuthor`).
  final BirthdayNoteLook? look;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final look = this.look ?? BirthdayNoteLook.forAuthor(note.authorId);
    final ink = look.ink(c);
    final name = shownName ?? note.authorName;
    return Semantics(
      container: true,
      label: strings.birthdayNoteLabel(name, note.words),
      excludeSemantics: true,
      child: Transform.rotate(
        angle: look.tilt,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: look.ground(c),
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
            boxShadow: context.shadows.shadowControl,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space2,
              children: [
                Text(
                  note.words,
                  style: AppTextStyles.callout.copyWith(color: ink),
                ),
                Row(
                  spacing: AppSpacing.space2,
                  children: [
                    AppAvatar(
                      name: note.authorName,
                      color: note.color,
                      size: AvatarSize.xs,
                      personId: note.authorId,
                    ),
                    Flexible(
                      child: Text(
                        name,
                        style: AppTextStyles.label.copyWith(color: ink),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
