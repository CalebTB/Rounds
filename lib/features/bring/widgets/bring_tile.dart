import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'bring_remove_badge.dart';
import 'bring_tile_line.dart';
import 'bring_tile_look.dart';
import 'bring_tile_motion.dart';

/// One thing on the bring list as a tile (MvpBring, MvpBringMine,
/// MvpBringHost, and the event page's card on MvpEvent). It sits in an
/// `AppTileGrid`, two per row.
///
/// At least `date-tile-lg` tall, `space-3` inside, `radius-md` corners:
/// the thing in `body-strong` at the top, wrapping (a word too long for
/// the line breaks rather than shrinks), and its [look]'s line at the
/// bottom (`BringTileLine`). Open things have a 2px `lavender` outline
/// and no ground; a friend's sits on `surface` (`bg` [onCard]) with the
/// 1px `outline`; yours fills `mint-tint`.
///
/// Callers key it by the thing's id, so that when its [look] changes the
/// tile plays Motion 20 · Claim an item from the look it had: on a claim
/// the mint fades in as the outline fades out, your face pops in and Undo
/// fades in where Claim was; every other change is one plain fast
/// crossfade, and nothing plays in reverse (`bring_tile_motion.dart`).
/// The tile keeps its size and place; no text changes size.
///
/// A screen reader hears the tile as one item, the thing and who has it
/// ("Turkey, Jordan"), then its Claim or Undo button, and the ×.
class BringTile extends StatefulWidget {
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
  State<BringTile> createState() => _BringTileState();
}

class _BringTileState extends State<BringTile> {
  /// Whether the last change of look was your claim, which pops your face
  /// in rather than only fading.
  bool _claimed = false;

  @override
  void didUpdateWidget(BringTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.look == widget.look) return;
    _claimed =
        oldWidget.look == BringTileLook.claimable &&
        widget.look == BringTileLook.yours;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final look = widget.look;
    final remove = widget.onRemove;
    final state = switch (look) {
      BringTileLook.claimable => null,
      BringTileLook.stillOpen => strings.bringStillOpen,
      BringTileLook.friends => widget.name,
      BringTileLook.yours => strings.bringYou,
    };
    final words = Padding(
      padding: const EdgeInsets.all(AppSpacing.space3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(
              end: remove == null ? 0 : AppSpacing.space6,
            ),
            child: ExcludeSemantics(
              child: Text(
                widget.label,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
          ),
          BringLineFade(
            child: BringTileLine(
              key: ValueKey((look, widget.name)),
              look: look,
              face: widget.face,
              name: widget.name,
              onClaim: widget.onClaim,
              onUndo: widget.onUndo,
              popFace: _claimed && !ReduceMotion.isOn(context),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: state == null ? widget.label : '${widget.label}, $state',
      child: Stack(
        // The tile takes the row's height the grid gives it.
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: BringGroundFade(
              child: DecoratedBox(
                key: ValueKey(look),
                decoration: _ground(c, look, onCard: widget.onCard),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
            child: words,
          ),
          if (remove != null)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: BringRemoveBadge(
                label: strings.bringRemove(widget.label),
                onTap: remove,
              ),
            ),
        ],
      ),
    );
  }

  /// The tile's ground and its outline, drawn inside its edge.
  static BoxDecoration _ground(
    AppColors c,
    BringTileLook look, {
    required bool onCard,
  }) {
    final corners = BorderRadius.circular(AppRadii.radiusMd);
    return switch (look) {
      BringTileLook.claimable || BringTileLook.stillOpen => BoxDecoration(
        borderRadius: corners,
        border: Border.all(color: c.lavender, width: Hairlines.ring),
      ),
      BringTileLook.friends => BoxDecoration(
        color: onCard ? c.bg : c.surface,
        borderRadius: corners,
        border: Border.all(color: c.outline),
      ),
      BringTileLook.yours => BoxDecoration(
        color: c.mintTint,
        borderRadius: corners,
      ),
    };
  }
}
