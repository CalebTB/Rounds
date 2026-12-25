import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The album with nothing in it yet (V2AlbumEmpty), in the middle of the
/// room under the title: the photo icon in `sunny-ink` on an `avatar-lg`
/// `sunny-tint` circle; `space-4` under it "Every event, in one place" in
/// `title-2` over its line in `callout` and `text-muted`, `space-1`
/// apart; and, `space-4` under, a medium Pick a past event, which opens
/// the Events tab on Past ([onPickPast]).
///
/// Without [onPickPast] there is no button, as an empty state has none
/// when the person can't fix the emptiness from here: once the group's
/// Rounds+ has ended nothing can be added, and another group's album has
/// no Events tab under it.
class AlbumEmpty extends StatelessWidget {
  const AlbumEmpty({super.key, this.onPickPast});

  final VoidCallback? onPickPast;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final pick = onPickPast;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space6,
        0,
        AppSpacing.space6,
        AppSpacing.space8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.avatarLg,
                minHeight: AppSizes.avatarLg,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.sunnyTint,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(
                    AppIcons.photo,
                    color: c.sunnyInk,
                    size: PhotoAmounts.emptyIcon,
                  ),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              Semantics(
                header: true,
                child: WidestWordFits(
                  child: Text(
                    strings.photosAlbumEmptyTitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.title2.copyWith(color: c.text),
                  ),
                ),
              ),
              Text(
                strings.photosAlbumEmptyMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ],
          ),
          if (pick != null)
            AppButton(
              label: strings.photosAlbumEmptyAction,
              size: AppButtonSize.medium,
              onPressed: pick,
            ),
        ],
      ),
    );
  }
}
