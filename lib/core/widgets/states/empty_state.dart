import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/widest_word_fits.dart';
import '../brand/circles_mark.dart';
import '../brand/mark_colors.dart';
import '../button/app_button.dart';
import '../button/button_tone.dart';
import '../icons/app_icons.dart';
import '../max_characters.dart';

/// What a screen shows when there is nothing in it yet: an invitation,
/// not an apology (EmptyState README, Full screen).
///
/// The quiet mark, a `title-2` heading, one or two lines of `callout` in
/// `text-muted`, and at most one medium primary button. Drop the button
/// when the person can't fix the emptiness themselves. The drifting
/// circles (Motion 13) come with the first screen that shows it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.padding = fullScreen,
  }) : assert((actionLabel == null) == (onAction == null));

  /// A whole screen's: `space-8` above and below, `space-6` at the sides
  /// (EmptyState README, Full screen).
  static const EdgeInsets fullScreen = EdgeInsets.symmetric(
    vertical: AppSpacing.space8,
    horizontal: AppSpacing.space6,
  );

  /// Under a list on the same screen, filling the space left: nothing
  /// above, `space-6` at the sides and below, as MvpCrewSolo draws it
  /// (`padding: 0 var(--space-6) var(--space-6)`).
  static const EdgeInsets underContent = EdgeInsets.fromLTRB(
    AppSpacing.space6,
    0,
    AppSpacing.space6,
    AppSpacing.space6,
  );

  final String title;
  final String message;
  final String? actionLabel;
  final AppIcons? actionIcon;
  final VoidCallback? onAction;

  /// Around it: [fullScreen], or [underContent] under a list.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = actionLabel;
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2),
            child: ExcludeSemantics(
              child: CirclesMark(
                colors: MarkColors.quiet(c, c.bg),
                size: AppSizes.avatarLg,
              ),
            ),
          ),
          Semantics(
            header: true,
            // A word wider than the line, as "anymore" is at the largest
            // text on a small phone, shrinks the heading rather than break.
            child: WidestWordFits(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.title2.copyWith(color: c.text),
              ),
            ),
          ),
          // At most about 30 characters wide (EmptyState README).
          MaxCharacters(
            characters: ComponentAmounts.messageMaxCharacters,
            style: AppTextStyles.callout,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ),
          if (label != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space3),
              child: AppButton(
                label: label,
                icon: actionIcon,
                size: AppButtonSize.medium,
                onPressed: onAction,
              ),
            ),
        ],
      ),
    );
  }
}

/// One empty section of a busy screen: a single row inside the section's
/// own card, with a `body-strong` line, a `footnote` line and an optional
/// small secondary button. No picture (EmptyState README, In a section).
class EmptySectionRow extends StatelessWidget {
  const EmptySectionRow({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  }) : assert((actionLabel == null) == (onAction == null));

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = actionLabel;
    return Row(
      spacing: AppSpacing.space3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              WidestWordFits(
                child: Text(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                ),
              ),
              Text(
                message,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        if (label != null)
          AppButton(
            label: label,
            size: AppButtonSize.small,
            tone: AppButtonTone.secondary,
            onPressed: onAction,
          ),
      ],
    );
  }
}
