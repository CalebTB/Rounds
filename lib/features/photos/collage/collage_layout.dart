import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';

/// The three ways a collage lays its photos out (V2CollageGrid,
/// V2CollageBig, V2CollagePrints).
enum CollageLayout {
  /// Even rows.
  grid,

  /// The first photo picked is the big one.
  big,

  /// Leaning prints with a white edge, one over the next.
  prints,
}

/// A photo's place in a layout, as shares of the room the photos have, and
/// how far it leans, in degrees.
typedef CollageCell = ({
  double left,
  double top,
  double wide,
  double tall,
  double lean,
});

/// Where [layout] puts [count] photos, one to six, in the order they were
/// picked (V2CollageSizes).
List<CollageCell> collageCells(CollageLayout layout, int count) => [
  for (final (left, top, wide, tall, lean) in switch (layout) {
    CollageLayout.grid => _grid,
    CollageLayout.big => _big,
    CollageLayout.prints => _prints,
  }[count - 1])
    (left: left, top: top, wide: wide, tall: tall, lean: lean),
];

typedef _Cell = (double, double, double, double, double);

const _third = 1 / 3;
const _twoThirds = 2 / 3;

const _grid = <List<_Cell>>[
  [(0, 0, 1, 1, 0)],
  [(0, 0, 1, .5, 0), (0, .5, 1, .5, 0)],
  [(0, 0, 1, .56, 0), (0, .56, .5, .44, 0), (.5, .56, .5, .44, 0)],
  [
    (0, 0, .5, .5, 0),
    (.5, 0, .5, .5, 0),
    (0, .5, .5, .5, 0),
    (.5, .5, .5, .5, 0),
  ],
  [
    (0, 0, .5, .55, 0),
    (.5, 0, .5, .55, 0),
    (0, .55, _third, .45, 0),
    (_third, .55, _third, .45, 0),
    (_twoThirds, .55, _third, .45, 0),
  ],
  [
    (0, 0, .5, _third, 0),
    (.5, 0, .5, _third, 0),
    (0, _third, .5, _third, 0),
    (.5, _third, .5, _third, 0),
    (0, _twoThirds, .5, _third, 0),
    (.5, _twoThirds, .5, _third, 0),
  ],
];

const _big = <List<_Cell>>[
  [(0, 0, 1, 1, 0)],
  [(0, 0, 1, .68, 0), (0, .68, 1, .32, 0)],
  [(0, 0, .64, 1, 0), (.64, 0, .36, .5, 0), (.64, .5, .36, .5, 0)],
  [
    (0, 0, 1, .68, 0),
    (0, .68, _third, .32, 0),
    (_third, .68, _third, .32, 0),
    (_twoThirds, .68, _third, .32, 0),
  ],
  [
    (0, 0, 1, .74, 0),
    (0, .74, .25, .26, 0),
    (.25, .74, .25, .26, 0),
    (.5, .74, .25, .26, 0),
    (.75, .74, .25, .26, 0),
  ],
  [
    (0, 0, _twoThirds, _twoThirds, 0),
    (_twoThirds, 0, _third, _third, 0),
    (_twoThirds, _third, _third, _third, 0),
    (0, _twoThirds, _third, _third, 0),
    (_third, _twoThirds, _third, _third, 0),
    (_twoThirds, _twoThirds, _third, _third, 0),
  ],
];

const _prints = <List<_Cell>>[
  [(.08, .07, .84, .86, -1.5)],
  [(.04, .05, .62, .52, -2), (.33, .43, .63, .52, 1.5)],
  [(.04, .04, .56, .46, -2), (.42, .27, .55, .46, 2), (.07, .51, .56, .46, -1)],
  [
    (.03, .05, .5, .44, -2),
    (.48, .03, .49, .44, 1.5),
    (.04, .51, .49, .44, 1),
    (.49, .5, .48, .44, -1.5),
  ],
  [
    (.03, .03, .48, .36, -2),
    (.5, .05, .47, .36, 1.5),
    (.25, .32, .5, .37, -1),
    (.03, .62, .48, .35, 1.5),
    (.5, .61, .47, .35, -2),
  ],
  [
    (.03, .03, .48, .33, -2),
    (.5, .02, .47, .33, 1.5),
    (.04, .34, .46, .33, 1.5),
    (.5, .335, .47, .33, -1),
    (.03, .65, .47, .33, -1),
    (.5, .645, .47, .33, 2),
  ],
];

/// One photo as it is drawn: the box it fills, how far it leans, in
/// radians, how wide its white edge is, how round its corners are and how
/// much of it shows.
@immutable
class CollagePiece {
  const CollagePiece({
    required this.box,
    this.lean = 0,
    this.edge = 0,
    this.corner = 0,
    this.shown = 1,
  });

  final Rect box;
  final double lean;
  final double edge;
  final double corner;
  final double shown;

  /// The same piece, seen through a picture drawn at [scale] with its top
  /// left at [at].
  CollagePiece placed(Offset at, double scale) => CollagePiece(
    box: Rect.fromLTWH(
      at.dx + box.left * scale,
      at.dy + box.top * scale,
      box.width * scale,
      box.height * scale,
    ),
    lean: lean,
    edge: edge * scale,
    corner: corner * scale,
    shown: shown,
  );

  CollagePiece showing(double shown) => CollagePiece(
    box: box,
    lean: lean,
    edge: edge,
    corner: corner,
    shown: shown,
  );

  static CollagePiece lerp(CollagePiece a, CollagePiece b, double t) =>
      CollagePiece(
        box: Rect.lerp(a.box, b.box, t)!,
        lean: lerpDouble(a.lean, b.lean, t)!,
        edge: math.max(0, lerpDouble(a.edge, b.edge, t)!),
        corner: math.max(0, lerpDouble(a.corner, b.corner, t)!),
        shown: clampDouble(lerpDouble(a.shown, b.shown, t)!, 0, 1),
      );
}

/// [count] photos laid out by [layout] in the collage as it is drawn,
/// `CollageAmounts.width` by `CollageAmounts.height`: half a gap off each
/// side that meets another photo, nothing off the outer ones.
List<CollagePiece> collagePieces(CollageLayout layout, int count) {
  const margin = CollageAmounts.margin;
  const wide = CollageAmounts.width - 2 * margin;
  const tall = CollageAmounts.height - margin - CollageAmounts.foot;
  const half = CollageAmounts.gap / 2;
  // The last cell of a row of thirds ends a hair under 1.
  const end = 1 - precisionErrorTolerance;
  final prints = layout == CollageLayout.prints;
  return [
    for (final cell in collageCells(layout, count))
      CollagePiece(
        box: Rect.fromLTRB(
          margin + cell.left * wide + (cell.left > 0 ? half : 0),
          margin + cell.top * tall + (cell.top > 0 ? half : 0),
          margin +
              (cell.left + cell.wide) * wide -
              (cell.left + cell.wide < end ? half : 0),
          margin +
              (cell.top + cell.tall) * tall -
              (cell.top + cell.tall < end ? half : 0),
        ),
        lean: cell.lean * math.pi / 180,
        edge: prints ? CollageAmounts.printEdge : 0,
        corner: prints ? 0 : AppRadii.radiusXs,
      ),
  ];
}
