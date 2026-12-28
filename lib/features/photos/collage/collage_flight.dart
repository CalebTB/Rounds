import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'collage_badge.dart';
import 'collage_drawing.dart';
import 'collage_layout.dart';

/// One photo's way between its tile and its place in the collage, both in
/// the screen's coordinates, and the number on its tile.
typedef CollageWay = ({
  String id,
  int number,
  CollagePiece tile,
  CollagePiece place,
});

/// The picked photos on their way from the grid into the collage, or back
/// (Motion 58, "they glide from the grid into the collage"), over
/// everything else on the screen, with their numbers fading as they go.
class CollageFlight extends StatelessWidget {
  const CollageFlight({
    super.key,
    required this.ways,
    required this.photos,
    required this.at,
    required this.numbersShown,
  });

  final List<CollageWay> ways;
  final Map<String, ui.Image?> photos;

  /// How far along they are: 0 on their tiles, 1 in the collage.
  final double at;

  /// How much of the numbers shows.
  final double numbersShown;

  @override
  Widget build(BuildContext context) {
    final pieces = [
      for (final way in ways)
        (way.id, CollagePiece.lerp(way.tile, way.place, at)),
    ];
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _FlightPainter(pieces, photos)),
            for (var i = 0; i < ways.length; i++)
              Positioned.fromRect(
                rect: pieces[i].$2.box,
                child: Opacity(
                  opacity: numbersShown * pieces[i].$2.shown,
                  child: CollageBadge(number: ways[i].number),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FlightPainter extends CustomPainter {
  const _FlightPainter(this.pieces, this.photos);

  final List<(String, CollagePiece)> pieces;
  final Map<String, ui.Image?> photos;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (id, piece) in pieces) {
      drawCollagePiece(canvas, piece, photos[id]);
    }
  }

  @override
  bool shouldRepaint(_FlightPainter old) =>
      !listEquals(old.pieces, pieces) || !mapEquals(old.photos, photos);
}
