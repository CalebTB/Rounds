import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../avatar/app_avatar.dart';
import '../avatar/avatar_color.dart';
import '../layout/one_line_text.dart';
import 'app_pick_tile.dart';
import 'tile_name_room.dart';
import 'tile_tick.dart';

/// A person to pick, as a tile (MvpSantaPair, "Who can't draw each
/// other?"; screen build notes, set 9: "Picking people uses person tiles,
/// two per row, plum with a tick when picked"). Add a pair and Transfer
/// ownership both use it, in an `AppTileGrid`.
///
/// At least `row-min` tall, `space-2` by `space-3` inside: their
/// `avatar-sm` face, their [name] in `body-strong` on one line, ending in
/// "…" when it is too long, and the tick at the end once [picked]. The
/// tick keeps its room while it is hidden, so a pick never moves the name.
/// The tile asks the grid for room for only the first few letters of the
/// name (`ComponentAmounts.personTileNameRoom`), so a long name ends in
/// "…" two per row rather than taking a row of its own. Picked,
/// the face takes a 2px `on-plum` ring, so a `plum` face still shows on
/// the plum tile. It moves as every pick tile does (`AppPickTile`, Motion
/// 19); [onTap] and [exclusive] are its.
///
/// With [card] it is New circle's white card (V2CircleNew): `surface`
/// with the `outline` edge, a `plum` edge and the tick once picked, and no
/// ring on the face (`AppPickTile.card`).
///
/// The face's initial is from [faceName], the person's own name, when the
/// tile says something else: "You" on the host's tile is still "C" in the
/// face for Caleb (MvpSantaPair). Without one it is [name]'s.
class AppPersonTile extends StatelessWidget {
  const AppPersonTile({
    super.key,
    required this.name,
    required this.color,
    required this.picked,
    required this.onTap,
    this.photo,
    this.personId,
    this.exclusive = false,
    this.faceName,
    this.card = false,
  });

  final String name;
  final String? faceName;
  final AvatarColor color;
  final ImageProvider? photo;

  /// Whose face this is, for their profile photo (`AppAvatar.personId`).
  final String? personId;
  final bool picked;
  final VoidCallback? onTap;
  final bool exclusive;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPickTile(
      picked: picked,
      onTap: onTap,
      exclusive: exclusive,
      card: card,
      builder: (context, ink) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space3,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              AppAvatar(
                name: faceName ?? name,
                color: color,
                photo: photo,
                personId: personId,
                ring: card ? null : c.onPlum.withValues(alpha: ink.picked),
              ),
              Expanded(
                child: TileNameRoom(
                  room:
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(AppTextStyles.bodyStrong.fontSize!) *
                      ComponentAmounts.personTileNameRoom,
                  child: OneLineText(
                    name,
                    style: AppTextStyles.bodyStrong.copyWith(color: ink.ink),
                  ),
                ),
              ),
              TileTick(picked: picked, color: ink.ink),
            ],
          ),
        ),
      ),
    );
  }
}
