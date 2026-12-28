// Where each layout puts one to six photos (photos-2 Part B;
// V2CollageGrid, V2CollageBig, V2CollagePrints, V2CollageSizes).
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/collage_amounts.dart';
import 'package:rounds/features/photos/collage/collage_layout.dart';

void main() {
  const margin = CollageAmounts.margin;
  final room = Rect.fromLTRB(
    margin,
    margin,
    CollageAmounts.width - margin,
    CollageAmounts.height - CollageAmounts.foot,
  );

  Matcher box(double left, double top, double wide, double tall) => isA<Rect>()
      .having((r) => r.left, 'left', closeTo(left, .5))
      .having((r) => r.top, 'top', closeTo(top, .5))
      .having((r) => r.width, 'width', closeTo(wide, .5))
      .having((r) => r.height, 'height', closeTo(tall, .5));

  test('four in a grid sit where V2CollageGrid draws them', () {
    final boxes = [
      for (final piece in collagePieces(CollageLayout.grid, 4)) piece.box,
    ];
    expect(boxes, [
      box(12, 12, 162, 186),
      box(178, 12, 162, 186),
      box(12, 202, 162, 186),
      box(178, 202, 162, 186),
    ]);
  });

  for (final count in [1, 2, 3, 4, 5, 6]) {
    for (final layout in [CollageLayout.grid, CollageLayout.big]) {
      test('$count in ${layout.name} fill the room, one gap apart', () {
        final boxes = [
          for (final piece in collagePieces(layout, count)) piece.box,
        ];
        expect(boxes, hasLength(count));
        final all = boxes.reduce((a, b) => a.expandToInclude(b));
        expect(all, box(room.left, room.top, room.width, room.height));
        for (var i = 0; i < count; i++) {
          for (var j = i + 1; j < count; j++) {
            // Each grown by just under half a gap still misses the other.
            const almost = CollageAmounts.gap / 2 - .01;
            expect(
              boxes[i].inflate(almost).overlaps(boxes[j].inflate(almost)),
              isFalse,
              reason: '$i and $j',
            );
          }
        }
      });
    }

    test('$count prints lean, edged, and stay inside the picture', () {
      final pieces = collagePieces(CollageLayout.prints, count);
      expect(pieces, hasLength(count));
      for (final piece in pieces) {
        expect(piece.edge, CollageAmounts.printEdge);
        expect(piece.lean, isNot(0));
        final (sin, cos) = (
          math.sin(piece.lean.abs()),
          math.cos(piece.lean.abs()),
        );
        final turned = Rect.fromCenter(
          center: piece.box.center,
          width: piece.box.width * cos + piece.box.height * sin,
          height: piece.box.width * sin + piece.box.height * cos,
        );
        expect(turned.left, greaterThan(0));
        expect(turned.top, greaterThan(0));
        expect(turned.right, lessThan(CollageAmounts.width));
        // Clear of the event's name under them.
        expect(turned.bottom, lessThan(CollageAmounts.height - 44));
      }
    });
  }

  test('the first photo picked is the big one', () {
    for (final count in [2, 3, 4, 5, 6]) {
      final sizes = [
        for (final piece in collagePieces(CollageLayout.big, count))
          piece.box.width * piece.box.height,
      ];
      expect(sizes.skip(1).every((size) => size < sizes.first), isTrue);
    }
  });
}
