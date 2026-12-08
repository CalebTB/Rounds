import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// What a pick tile paints at a point between resting and picked: its
/// [ground], its [edge], its words' [ink] and their quieter [muted] ink,
/// and how far picked it is, [picked], from 0 to 1.
@immutable
class TileInk {
  const TileInk({
    required this.ground,
    required this.edge,
    required this.ink,
    required this.muted,
    required this.picked,
  });

  /// Resting is `bg` with the `outline` edge, `text` and `text-muted`;
  /// picked is `plum` with no edge, `on-plum` and `on-plum-muted` (Motion
  /// 19 · Tile pick and MvpSantaPair). [t] runs from one to the other.
  factory TileInk.at(AppColors c, double t) => TileInk(
    ground: Color.lerp(c.bg, c.plum, t)!,
    edge: Color.lerp(c.outline, c.outline.withValues(alpha: 0), t)!,
    ink: Color.lerp(c.text, c.onPlum, t)!,
    muted: Color.lerp(c.textMuted, c.onPlumMuted, t)!,
    picked: t,
  );

  /// A pill tile on a screen's `bg` (MvpSettings' reminder times):
  /// resting is `surface` with a `fill` ring, `text-muted` words; picked is
  /// `plum` with no ring and `on-plum` words, as [TileInk.at].
  factory TileInk.pill(AppColors c, double t) => TileInk(
    ground: Color.lerp(c.surface, c.plum, t)!,
    edge: Color.lerp(c.fill, c.fill.withValues(alpha: 0), t)!,
    ink: Color.lerp(c.textMuted, c.onPlum, t)!,
    muted: Color.lerp(c.textMuted, c.onPlumMuted, t)!,
    picked: t,
  );

  /// A card tile on a screen's `bg` (V2CircleNew's "Who's in"): `surface`
  /// throughout, `text` words; resting has the `outline` edge, picked a
  /// `plum` edge `Hairlines.ring` wide, and the tick says it is picked.
  factory TileInk.card(AppColors c, double t) => TileInk(
    ground: c.surface,
    edge: Color.lerp(c.outline, c.plum, t)!,
    ink: c.text,
    muted: c.textMuted,
    picked: t,
  );

  final Color ground;
  final Color edge;
  final Color ink;
  final Color muted;
  final double picked;
}

/// A tile you pick, as Motion 19 · Tile pick draws it: on a sheet's
/// `surface`, `bg` with the `outline` edge and `radius-md` corners, and
/// `plum` with `on-plum` words once [picked]. [builder] draws what is on
/// it in the [TileInk] of the moment, and puts its `TileTick` where the
/// tile's kind has it: at the end for a person, in the corner for Repeats.
///
/// The tile pressed squeezes (Motion 11 · Press feedback), it fills plum
/// as an old one empties, both in `durationFast`, and each pick gives a
/// light haptic. Picked is never colour alone: the tick is always there.
/// With Reduce Motion on nothing scales; the fill already fades.
///
/// With [pill] it is the pill a screen's own short choices use, as
/// Settings' reminder times (MvpSettings): `radius-pill`, `surface` with a
/// `fill` ring until picked (`TileInk.pill`).
///
/// With [card] it is the card a screen's own list of people uses, as New
/// circle draws it (V2CircleNew): `surface` with the `outline` edge, and a
/// `plum` edge once picked, the words staying `text` (`TileInk.card`).
///
/// The caller owns the pick: a tap calls [onTap], and the tile shows what
/// it is passed back as [picked]. A null [onTap] can't be tapped. A screen
/// reader hears it as a checkbox, ticked or not; with [exclusive], as one
/// of a radio group (`AppTileGrid.exclusive`), the picked one "selected".
class AppPickTile extends StatelessWidget {
  const AppPickTile({
    super.key,
    required this.picked,
    required this.onTap,
    required this.builder,
    this.exclusive = false,
    this.pill = false,
    this.card = false,
  });

  final bool picked;
  final VoidCallback? onTap;
  final Widget Function(BuildContext context, TileInk ink) builder;
  final bool exclusive;
  final bool pill;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tap = onTap;
    // The board fades the fill and the ink on `ease`; the token is
    // easeSettle.
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return Pressable(
      onTap: tap == null
          ? null
          : () {
              unawaited(HapticFeedback.lightImpact());
              tap();
            },
      // As a choice's options are, one of a radio group is a button.
      isButton: exclusive,
      selected: exclusive ? picked : null,
      checked: exclusive ? null : picked,
      child: KeptTween<double>(
        tween: Tween(end: picked ? 1 : 0),
        duration: plan.duration,
        curve: plan.curve,
        builder: (context, t, _) {
          final ink = pill
              ? TileInk.pill(c, t)
              : card
              ? TileInk.card(c, t)
              : TileInk.at(c, t);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: ink.ground,
              borderRadius: BorderRadius.circular(
                pill ? AppRadii.radiusPill : AppRadii.radiusMd,
              ),
              border: pill
                  ? Border.all(color: ink.edge, width: Hairlines.ring)
                  : card
                  ? Border.all(
                      color: ink.edge,
                      width: lerpDouble(
                        const BorderSide().width,
                        Hairlines.ring,
                        t,
                      )!,
                    )
                  : Border.all(color: ink.edge),
            ),
            child: builder(context, ink),
          );
        },
      ),
    );
  }
}
