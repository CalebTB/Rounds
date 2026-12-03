import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import 'bring_tile_look.dart';

/// One thing on the bring list as a tile. CONTRACT STUB: the tile builder
/// replaces this file, keeping this constructor.
class BringTile extends StatelessWidget {
  const BringTile({
    super.key,
    required this.label,
    required this.look,
    this.face,
    this.name,
    this.onClaim,
    this.onUndo,
    this.onRemove,
    this.onCard = false,
  });

  /// What's needed: "Cranberry sauce".
  final String label;
  final BringTileLook look;

  /// Who's bringing it, for [BringTileLook.friends] and
  /// [BringTileLook.yours]; null while it's open.
  final AvatarPerson? face;

  /// Their first name, or "You" for [BringTileLook.yours].
  final String? name;

  /// Claim, for [BringTileLook.claimable].
  final VoidCallback? onClaim;

  /// Undo, for [BringTileLook.yours].
  final VoidCallback? onUndo;

  /// The ×, shown only when set: the host on every tile, whoever added it
  /// on their own open one (`BringList.canRemove`).
  final VoidCallback? onRemove;

  /// On the event page's card, where a friend's tile sits on `bg` rather
  /// than `surface`.
  final bool onCard;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
