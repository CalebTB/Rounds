import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'photo_open_button.dart';

/// The bar over the open photo (V2PhotoOpen): Close, which photo of the
/// event's this is, and the three dots that open its menu, at least
/// `top-bar` tall under the status bar, `space-4` from the sides.
class PhotoOpenTopBar extends StatelessWidget {
  const PhotoOpenTopBar({
    super.key,
    required this.count,
    required this.onClose,
    required this.onMore,
  });

  /// "1 of 24", or null until the event's photos have been read.
  final String? count;
  final VoidCallback onClose;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final count = this.count;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.topBar),
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              AppIconButton(
                icon: AppIcons.close,
                semanticLabel: strings.photoOpenClose,
                onPressed: onClose,
              ),
              Expanded(
                child: count == null
                    ? const SizedBox.shrink()
                    : Text(
                        count,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.calloutStrong.copyWith(
                          color: context.colors.text,
                        ),
                      ),
              ),
              AppIconButton(
                icon: AppIcons.more,
                semanticLabel: strings.photoOpenMore,
                onPressed: onMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What sits under the open photo (V2PhotoOpen): who added it and when,
/// then `space-3` under it Save and Share side by side, `space-2` apart,
/// `space-4` from the sides and `space-3` above the home indicator. The
/// `space-3` over it keeps a toast as far above the name as V2PhotoSaved
/// draws it.
class PhotoOpenFooter extends StatelessWidget {
  const PhotoOpenFooter({
    super.key,
    required this.personId,
    required this.name,
    required this.when,
    required this.saved,
    required this.onSave,
    required this.onShare,
    this.shareKey,
  });

  /// Who added the photo, for their face.
  final String personId;

  /// Their first name, "You" or "Someone".
  final String name;

  /// "Sat, Oct 17 · 9:42 PM".
  final String when;

  /// Whether this photo has been saved to the phone: Save reads "Saved"
  /// beside a check (V2PhotoSaved).
  final bool saved;
  final VoidCallback? onSave;
  final VoidCallback? onShare;

  /// On Share, so the share sheet can open from it.
  final Key? shareKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.space3,
          bottom: AppSpacing.space3,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space3,
          children: [
            MergeSemantics(
              child: Row(
                spacing: AppSpacing.space3,
                children: [
                  ExcludeSemantics(
                    child: AppAvatar(
                      name: name,
                      color: AvatarColor.forPerson(personId),
                      personId: personId,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.calloutStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                        Text(
                          when,
                          style: AppTextStyles.footnote.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              spacing: AppSpacing.space2,
              children: [
                Expanded(
                  child: PhotoOpenButton(
                    icon: saved ? AppIcons.check : AppIcons.photoSave,
                    label: saved
                        ? strings.photoOpenSaved
                        : strings.photoOpenSave,
                    onPressed: saved ? null : onSave,
                    keepsLook: saved,
                  ),
                ),
                Expanded(
                  child: PhotoOpenButton(
                    key: shareKey,
                    icon: AppIcons.share,
                    label: strings.photoOpenShare,
                    onPressed: onShare,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
