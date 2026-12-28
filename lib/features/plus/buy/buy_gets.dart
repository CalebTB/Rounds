import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What Rounds+ brings (V2PlusBuy): six things, each an icon on a `surface`
/// tile, its name in `callout-strong` and a line in `footnote`. The only
/// place in the app that lists them (Caleb, Dec 27, 2026).
///
/// Given more height than they need, they spread over it evenly, never
/// closer than [gap].
class BuyGets extends StatelessWidget {
  const BuyGets({super.key, this.gap = AppSpacing.space2});

  final double gap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final gets = [
      (
        AppIcons.photo,
        strings.plusBuyGetsPhotos,
        strings.plusBuyGetsPhotosDetail,
      ),
      (
        AppIcons.theme,
        strings.plusBuyGetsTheme,
        strings.plusBuyGetsThemeDetail,
      ),
      (
        AppIcons.chatSquare,
        strings.plusBuyGetsChats,
        strings.plusBuyGetsChatsDetail,
      ),
      (
        AppIcons.searchLight,
        strings.plusBuyGetsSearch,
        strings.plusBuyGetsSearchDetail,
      ),
      (
        AppIcons.moreRoom,
        strings.plusBuyGetsRoom,
        strings.plusBuyGetsRoomDetail,
      ),
      (
        AppIcons.twinkle,
        strings.plusBuyGetsExtras,
        strings.plusBuyGetsExtrasDetail,
      ),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.plusBuyGets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        spacing: gap,
        children: [
          for (final (icon, title, detail) in gets)
            _Get(icon: icon, title: title, detail: detail),
        ],
      ),
    );
  }
}

class _Get extends StatelessWidget {
  const _Get({required this.icon, required this.title, required this.detail});

  final AppIcons icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          SizedBox.fromSize(
            size: const Size.square(AppSizes.avatarSm),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadii.radiusXs),
              ),
              child: Center(
                child: AppIcon(icon, size: AppSizes.iconSm, color: c.text),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                WidestWordFits(
                  child: Text(
                    title,
                    style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                  ),
                ),
                WidestWordFits(
                  child: Text(
                    detail,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
