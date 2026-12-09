import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'bring_landing_rows.dart';
import 'bring_remove_badge.dart';
import 'bring_row_end.dart';
import 'bring_tile_look.dart';
import 'bring_tile_motion.dart';

/// One thing on the bring list as a row (Caleb, Dec 8: rows in place of
/// the boards' tiles, so a long list stays compact, each its own rounded
/// card so no two run together). The rows stack `space-2` apart on the
/// Bring list screen, on `surface` with the `outline` ring, `radius-md`;
/// and on the event page card ([inCard]), on `bg`, `radius-sm`.
///
/// At least `row-min` tall, `space-4` in at the sides (`space-3` in a
/// card) and `space-1` above and below, so a row with a button is still
/// only `row-min`: the thing in `body-strong`,
/// wrapping, and its [look]'s end at the row's end (`BringRowEnd`), going
/// under the words once the two wouldn't fit side by side, at the largest
/// text (`TextAndEnd`). Yours fills `mint-tint` instead. The × for
/// whoever can remove it sits at the very end.
///
/// Callers key it by the thing's id, so that when its [look] changes the
/// row plays Motion 20 · Claim an item from the look it had: the mint
/// fades in, the old end sinks away and the new one rises in, and on a
/// claim your face pops in (`bring_tile_motion.dart`). The row keeps its
/// size and place; no text changes size. A row that has just landed
/// flashes `mint-tint` first (`BringLandingRows`).
///
/// A screen reader hears the row as one item, the thing and who has it
/// ("Turkey, Jordan"), then its Claim or Undo button, and the ×.
class BringRow extends StatefulWidget {
  const BringRow({
    super.key,
    required this.label,
    required this.look,
    this.face,
    this.name,
    this.onClaim,
    this.onUndo,
    this.onRemove,
    this.inCard = false,
  });

  /// What's needed: "Cranberry sauce".
  final String label;
  final BringTileLook look;

  /// Who's bringing it; null while it's open.
  final AvatarPerson? face;

  /// Their first name, or "You" for [BringTileLook.yours].
  final String? name;

  /// Claim, for [BringTileLook.claimable].
  final VoidCallback? onClaim;

  /// Undo, for [BringTileLook.yours].
  final VoidCallback? onUndo;

  /// The ×, shown only when set (`BringList.canRemove`).
  final VoidCallback? onRemove;

  /// Among the event page card's rows rather than in a list group.
  final bool inCard;

  @override
  State<BringRow> createState() => _BringRowState();
}

class _BringRowState extends State<BringRow> {
  /// Whether the last change of look was your claim, which pops your face
  /// in rather than only fading.
  bool _claimed = false;

  @override
  void didUpdateWidget(BringRow oldWidget) {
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
    final yours = look == BringTileLook.yours;
    final remove = widget.onRemove;
    final state = switch (look) {
      BringTileLook.claimable => null,
      BringTileLook.stillOpen => strings.bringStillOpen,
      BringTileLook.friends => widget.name,
      BringTileLook.yours => strings.bringYou,
    };
    final inCard = widget.inCard;
    final side = inCard ? AppSpacing.space3 : AppSpacing.space4;
    final radius = BorderRadius.circular(
      inCard ? AppRadii.radiusSm : AppRadii.radiusMd,
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          side,
          AppSpacing.space1,
          remove == null ? side : 0,
          AppSpacing.space1,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextAndEnd(
                text: ExcludeSemantics(
                  child: Text(
                    widget.label,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                ),
                end: BringLineFade(
                  child: BringRowEnd(
                    key: ValueKey((look, widget.name)),
                    look: look,
                    face: widget.face,
                    name: widget.name,
                    onClaim: widget.onClaim,
                    onUndo: widget.onUndo,
                    popFace: _claimed && !ReduceMotion.isOn(context),
                  ),
                ),
              ),
            ),
            if (remove != null)
              BringRemoveBadge(
                label: strings.bringRemove(widget.label),
                onTap: remove,
              ),
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      label: state == null ? widget.label : '${widget.label}, $state',
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: BringGroundFade(
              child: _Ground(
                key: ValueKey(yours),
                color: yours
                    ? c.mintTint
                    : inCard
                    ? c.bg
                    : c.surface,
                radius: radius,
                ringed: !yours && !inCard,
              ),
            ),
          ),
          row,
        ],
      ),
    );
  }
}

/// A row's ground in [color], rounded [radius], with the `outline` ring
/// when [ringed]. While the row is landing it flashes `mint-tint` first
/// (`BringLanding`), under the words.
class _Ground extends StatelessWidget {
  const _Ground({
    super.key,
    required this.color,
    required this.radius,
    required this.ringed,
  });

  final Color color;
  final BorderRadius radius;
  final bool ringed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final flash = BringLanding.flashOf(context);
    BoxDecoration paint(double flashed) => BoxDecoration(
      color: Color.lerp(color, c.mintTint, flashed),
      borderRadius: radius,
      border: ringed ? Border.all(color: c.outline) : null,
    );
    if (flash == null) return DecoratedBox(decoration: paint(0));
    return AnimatedBuilder(
      animation: flash,
      builder: (context, _) => DecoratedBox(decoration: paint(flash.value)),
    );
  }
}
