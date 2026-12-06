import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../layout/widest_word_fits.dart';
import '../brand/circles_apart.dart';
import '../button/app_button.dart';
import '../button/button_tone.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../max_characters.dart';

/// What a screen shows when its first load failed (ErrorState README,
/// Full screen): the two circles pulled apart, a `title-2` heading that
/// names what failed, a `callout` line with the fix and a reassurance when
/// it is true, and one medium secondary "Try again".
///
/// Pass [retrying] while the retry runs; the button shows the loader.
///
/// [ErrorState.wayBack] is the same state where trying again can't help,
/// and [ErrorState.action] where the way on is one main step.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.message,
    required VoidCallback this.onRetry,
    this.retrying = false,
  }) : backLabel = null,
       onBack = null,
       picture = null,
       _leads = false;

  /// When trying again can't help, as for an event that isn't there or
  /// can't be seen: it says so and offers the way back instead (ErrorState
  /// README, "If retrying can't help … say so and offer the way back
  /// instead"). The button, medium secondary as Try again is, is
  /// [backLabel]: where it goes, "Back to Events".
  const ErrorState.wayBack({
    super.key,
    required this.title,
    required this.message,
    required String this.backLabel,
    required VoidCallback this.onBack,
  }) : onRetry = null,
       retrying = false,
       picture = null,
       _leads = false;

  /// When the way on is one main step rather than trying again, as Sign in
  /// again on "You've been signed out" (MvpSysSignedOut): the button is
  /// medium primary, [actionLabel], with no icon. [picture] takes the
  /// circles' place where the board shows another, as the mark on Update
  /// required (MvpSysUpdate).
  const ErrorState.action({
    super.key,
    required this.title,
    required this.message,
    required String actionLabel,
    required VoidCallback onAction,
    this.picture,
  }) : backLabel = actionLabel,
       onBack = onAction,
       onRetry = null,
       retrying = false,
       _leads = true;

  /// What failed, in the person's words: "Couldn't load your events".
  final String title;

  /// The fix, and "Nothing has been lost." when that is true.
  final String message;
  final VoidCallback? onRetry;
  final bool retrying;

  /// The way back's label and what it does, in place of Try again.
  final String? backLabel;
  final VoidCallback? onBack;

  /// Decoration in place of the two circles pulled apart, or null for them.
  final Widget? picture;

  /// Whether [backLabel] is the way on, in primary, not a way back.
  final bool _leads;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final back = backLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.space8,
        horizontal: AppSpacing.space6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2),
            child: ExcludeSemantics(
              child: picture ?? const CirclesApart(height: AppSizes.avatarLg),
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
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: back == null
                ? AppButton(
                    label: words.errorStateTryAgain,
                    loadingLabel: words.errorStateTryingAgain,
                    loading: retrying,
                    icon: AppIcons.retry,
                    size: AppButtonSize.medium,
                    tone: AppButtonTone.secondary,
                    onPressed: onRetry,
                  )
                // It never loads, so it is as wide as its label.
                : AppButton(
                    label: back,
                    size: AppButtonSize.medium,
                    tone: _leads
                        ? AppButtonTone.primary
                        : AppButtonTone.secondary,
                    onPressed: onBack,
                  ),
          ),
        ],
      ),
    );
  }
}

/// One failed section of a screen, inside the section's own card: a
/// `danger` icon, a `body-strong` line, a `footnote` line and a small
/// secondary Retry (ErrorState README, In a section). The rest of the
/// screen stays.
class ErrorSectionRow extends StatelessWidget {
  const ErrorSectionRow({
    super.key,
    required this.title,
    required this.message,
    required this.onRetry,
    this.retrying = false,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final retry = AppLocalizations.of(context).errorStateRetry;
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          AppIcon(AppIcons.alert, color: c.danger),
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
          AppButton(
            label: retry,
            // It says Retry while it works too.
            loadingLabel: retry,
            loading: retrying,
            size: AppButtonSize.small,
            tone: AppButtonTone.secondary,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
