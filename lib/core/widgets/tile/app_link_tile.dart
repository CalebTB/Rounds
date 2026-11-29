import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/one_line_text.dart';
import '../layout/one_word_fits.dart';
import '../motion/pressable.dart';
import 'link_site.dart';

/// A link on a wish list, as a tile (MvpSantaIn and MvpSantaRevealed;
/// screen build notes, set 9: "the tile shows the name and the site and
/// opens the browser"). It sits in an `AppTileGrid`.
///
/// A plain tile: `surface` with the `outline` edge and `radius-md`
/// corners, at least `date-tile-lg` tall, `space-3` inside. Its [name] in
/// `body-strong` at the top, and at the bottom the link icon and the site
/// in `footnote`, `text-muted`, on one line. With no name, the site takes
/// the name's place and the line under it goes (MvpSantaInEdit, "Left
/// empty, the tile shows the site's name"). Nothing is fetched from the
/// site.
///
/// The whole tile is [onTap]'s target: the screen opens [link] in the
/// browser. With [onRemove], on your own list, a `fill` badge with a cross
/// sits in its top corner, inside a `tap-min` target, and the name keeps
/// clear of it.
class AppLinkTile extends StatelessWidget {
  const AppLinkTile({
    super.key,
    required this.link,
    required this.onTap,
    this.name,
    this.onRemove,
  });

  final Uri link;
  final String? name;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final site = siteOf(link);
    final given = name?.trim() ?? '';
    final title = given.isEmpty ? site : given;
    final remove = onRemove;
    final tile = Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.space2,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: remove == null ? 0 : AppSpacing.space6,
                  ),
                  child: OneWordFits(
                    title,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                ),
                if (given.isNotEmpty) _SiteLine(site: site),
              ],
            ),
          ),
        ),
      ),
    );
    if (remove == null) return tile;
    return Stack(
      // The tile takes the row's height the grid gives it.
      fit: StackFit.passthrough,
      children: [
        tile,
        PositionedDirectional(
          top: 0,
          end: 0,
          child: _RemoveBadge(
            label: AppLocalizations.of(context).tileRemoveLink(title),
            onTap: remove,
          ),
        ),
      ],
    );
  }
}

/// The link icon and the site, on one line.
class _SiteLine extends StatelessWidget {
  const _SiteLine({required this.site});

  final String site;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        AppIcon(
          AppIcons.link,
          size: ComponentAmounts.tileSiteIcon,
          color: muted,
        ),
        Flexible(
          child: OneLineText(
            site,
            style: AppTextStyles.footnote.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}

/// The `avatar-xs` `fill` badge with a cross, `space-2` in from the
/// tile's corner, in a `tap-min` target that the corner holds.
class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Align(
          alignment: AlignmentDirectional.topEnd,
          widthFactor: 1,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppSpacing.space2,
              end: AppSpacing.space2,
            ),
            child: SizedBox(
              width: AppSizes.avatarXs,
              height: AppSizes.avatarXs,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.fill,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.close,
                    size: ComponentAmounts.tileRemoveIcon,
                    color: c.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
