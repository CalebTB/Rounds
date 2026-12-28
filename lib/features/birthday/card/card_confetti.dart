import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Confetti over the room it is given: each of [pieces] at its share of the
/// room's width and height, in its shape and colour, turned by its share
/// of `confetti-turn` (V2BdayCardOpen, V2BdayEnvelope). Shapes with no
/// words, so a screen reader never hears them (Builds 23).
///
/// With [onPlum], over the opened card's plum, the coral pieces are
/// `accent-on-primary`: coral in the app's own look, and in a group's
/// theme the accent that reads on its plum (themes-1).
class CardConfetti extends StatelessWidget {
  const CardConfetti({super.key, required this.pieces, this.onPlum = false});

  final List<ConfettiPiece> pieces;

  /// Whether the room is `plum`.
  final bool onPlum;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, room) => Stack(
            clipBehavior: Clip.none,
            children: [
              for (final piece in pieces)
                Positioned(
                  left: piece.left * room.maxWidth,
                  top: piece.top * room.maxHeight,
                  child: Transform.rotate(
                    angle: piece.turn * AppAngles.confettiTurn,
                    child: _Piece(piece: piece, color: _color(c, piece.tint)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _color(AppColors c, ConfettiTint tint) => switch (tint) {
    ConfettiTint.coral => onPlum ? c.accentOnPrimary : c.coral,
    ConfettiTint.sunny => c.sunny,
    ConfettiTint.mint => c.mint,
    ConfettiTint.lavender => c.lavender,
  };
}

class _Piece extends StatelessWidget {
  const _Piece({required this.piece, required this.color});

  final ConfettiPiece piece;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (wide, tall, corner) = switch (piece.shape) {
      ConfettiShape.dot => (
        AppSpacing.space2,
        AppSpacing.space2,
        AppRadii.radiusPill,
      ),
      ConfettiShape.square => (
        AppSpacing.space2,
        AppSpacing.space2,
        AppSpacing.space1 / 2,
      ),
      ConfettiShape.bar => (
        AppSpacing.space1,
        AppSpacing.space4,
        AppRadii.radiusPill,
      ),
      ConfettiShape.thinBar => (
        BirthdayAmounts.envelopeBarWidth,
        AppSpacing.space4,
        BirthdayAmounts.envelopeBarRadius,
      ),
    };
    return SizedBox(
      width: wide,
      height: tall,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.all(Radius.circular(corner)),
        ),
      ),
    );
  }
}
