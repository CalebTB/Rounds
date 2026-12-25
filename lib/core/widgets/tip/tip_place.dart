import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

/// Which side of its control a tip's bubble sits on.
enum TipSide { above, below }

/// Where a tip's bubble goes for one clear spot (Tip README, Anatomy): on
/// the side of the control with more room, `TourAmounts.tipGap` from the
/// spot, the screen's width less `TourAmounts.tipInset` each side, with its
/// pointer aimed at the control's middle and clear of the bubble's corners.
@immutable
class TipPlace {
  const TipPlace._({
    required this.side,
    required this.room,
    required this.pointerLeft,
  });

  /// The place for [spot] on a screen of [screen] with the phone's
  /// [safeArea] at its edges.
  factory TipPlace.of({
    required Rect spot,
    required Size screen,
    required EdgeInsets safeArea,
  }) {
    const inset = TourAmounts.tipInset;
    final top = safeArea.top + inset;
    final bottom = screen.height - safeArea.bottom - inset;
    final above = spot.top - TourAmounts.tipGap - top;
    final below = bottom - (spot.bottom + TourAmounts.tipGap);
    final side = below >= above ? TipSide.below : TipSide.above;
    final room = side == TipSide.below
        ? Rect.fromLTRB(
            inset,
            spot.bottom + TourAmounts.tipGap,
            screen.width - inset,
            bottom,
          )
        : Rect.fromLTRB(
            inset,
            top,
            screen.width - inset,
            spot.top - TourAmounts.tipGap,
          );
    const corner = AppRadii.radiusLg;
    final most = room.width - corner - TourAmounts.pointerSize;
    final aimed = spot.center.dx - room.left - TourAmounts.pointerSize / 2;
    return TipPlace._(
      side: side,
      room: room,
      pointerLeft: most < corner ? room.width / 2 : aimed.clamp(corner, most),
    );
  }

  final TipSide side;

  /// All the room the bubble may take, in the screen's coordinates: from
  /// its edge facing the spot to the screen's safe edge. At rest the
  /// bubble sits against the edge facing the spot; at the largest text it
  /// fills the room.
  final Rect room;

  /// The pointer's left edge, from the bubble's left edge.
  final double pointerLeft;
}
