import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/new_dot.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'inbox_words.dart';

/// One row of the bell's list (MvpInbox): its picture at `avatar-sm`,
/// with the coral New dot on a New row; the sentence in `callout` with the
/// person's name in `callout-strong`; when it came in `footnote` and
/// `text-muted`; and, on a row that still waits on you, a small button at
/// its end. `space-3` by `space-4` padding, `space-3` between its parts,
/// and the group's hairline above it.
///
/// The whole row opens what it is about, and so does its button, unless
/// [actionEnabled] is false (Pay while offline), when the button is off and
/// the row alone opens. When the
/// button would crowd the words, at the largest text on a small phone, it
/// goes under them (`TextAndEnd`); a word wider than the whole line
/// shrinks the sentence rather than break (`WidestWordFits`).
class InboxRow extends StatelessWidget {
  const InboxRow({
    super.key,
    required this.picture,
    required this.sentence,
    required this.when,
    required this.onOpen,
    this.isNew = false,
    this.action,
    this.actionTone = AppButtonTone.secondary,
    this.actionEnabled = true,
  });

  /// The person's avatar, or a picture for a row with no person.
  final Widget picture;
  final InboxSentence sentence;

  /// When it came: "2 hours ago".
  final String when;
  final VoidCallback onOpen;
  final bool isNew;

  /// The button's label ("Reply"), on a row that still waits on you.
  final String? action;
  final AppButtonTone actionTone;

  /// Whether the button can be tapped.
  final bool actionEnabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = sentence.name;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: sentence.before),
                if (name != null)
                  TextSpan(
                    text: name,
                    style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                  ),
                TextSpan(text: sentence.after),
              ],
            ),
            style: AppTextStyles.callout.copyWith(color: c.text),
          ),
        ),
        Text(when, style: AppTextStyles.footnote.copyWith(color: c.textMuted)),
      ],
    );
    final label = action;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space3,
      ),
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              picture,
              if (isNew)
                PositionedDirectional(
                  top: -AppSpacing.space1 / 2,
                  end: -AppSpacing.space1 / 2,
                  child: Semantics(
                    label: strings.inboxNewDot,
                    child: NewDot(
                      ring: c.surface,
                      size: ComponentAmounts.inboxNewDot,
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: label == null
                ? words
                : TextAndEnd(
                    text: words,
                    end: AppButton(
                      label: label,
                      size: AppButtonSize.small,
                      tone: actionTone,
                      onPressed: actionEnabled ? onOpen : null,
                    ),
                  ),
          ),
        ],
      ),
    );
    return Pressable(
      onTap: onOpen,
      child: RowHairline(hasLeading: true, child: row),
    );
  }
}
