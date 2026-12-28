// The shared picture itself (photos-2 Part B; the plan's "Done when": "a
// collage of one to six photos looks right in each layout"): drawn again
// at its own size, with every photo where the layout puts it.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/collage_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/collage/collage_drawing.dart';
import 'package:rounds/features/photos/collage/collage_layout.dart';
import 'package:rounds/features/photos/collage/collage_writer.dart';

import '../../../support/real_font.dart';

const _inks = [
  Color(0xFFFF0000),
  Color(0xFF00FF00),
  Color(0xFF0000FF),
  Color(0xFFFFFF00),
  Color(0xFFFF00FF),
  Color(0xFF00FFFF),
];

Future<ui.Image> _photo(Color ink) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(ink, BlendMode.src);
  return recorder.endRecording().toImage(40, 30);
}

void main() {
  setUpAll(loadRoboto);

  Future<img.Image> write(
    WidgetTester tester,
    CollageLayout layout,
    int count, {
    String title = 'Bonfire night',
  }) async {
    final file = await tester.runAsync(
      () async => writeCollage(
        layout: layout,
        photos: [for (var i = 0; i < count; i++) await _photo(_inks[i])],
        words: CollageWords(
          title: title,
          day: 'October 17, 2026',
          mark: 'rounds',
        ),
        font: const TextStyle(fontFamily: 'Roboto'),
        direction: TextDirection.ltr,
      ),
    );
    return img.decodeJpg(file!)!;
  }

  const scale = CollageAmounts.sharedWidth / CollageAmounts.width;

  void expectInk(img.Image made, Offset at, Color ink, String what) {
    final pixel = made.getPixel(
      (at.dx * scale).round(),
      (at.dy * scale).round(),
    );
    expect(pixel.r, closeTo(ink.r * 255, 24), reason: '$what, red');
    expect(pixel.g, closeTo(ink.g * 255, 24), reason: '$what, green');
    expect(pixel.b, closeTo(ink.b * 255, 24), reason: '$what, blue');
  }

  for (final layout in CollageLayout.values) {
    testWidgets('one to six photos in ${layout.name}', (tester) async {
      for (var count = 1; count <= CollageAmounts.most; count++) {
        final made = await write(tester, layout, count);
        expect(made.width, CollageAmounts.sharedWidth);
        expect(made.height, CollageAmounts.sharedHeight);
        final pieces = collagePieces(layout, count);
        for (var i = 0; i < count; i++) {
          // Off its middle, away from prints lying over it.
          expectInk(
            made,
            pieces[i].box.center,
            _inks[i],
            'photo ${i + 1} of $count',
          );
        }
        expectInk(
          made,
          const Offset(2, 2),
          layout == CollageLayout.prints
              ? AppColors.light.fill
              : AppColors.light.surface,
          'the corner, square',
        );
      }
    });
  }

  testWidgets('a long name stops short of the mark', (tester) async {
    final made = await write(
      tester,
      CollageLayout.grid,
      1,
      title: 'The bonfire night that went on and on until the morning after',
    );
    // The mark's own room at the end, and the gap before it, are clear of
    // the name: its line is empty just left of the mark.
    final mark = TextPainter(
      text: const TextSpan(text: 'rounds', style: AppTextStyles.wordmarkSm),
      textDirection: TextDirection.ltr,
    )..layout();
    final gap =
        CollageAmounts.width -
        CollageAmounts.margin -
        mark.width -
        AppSpacing.space3 / 2;
    for (
      var y = CollageAmounts.height - CollageAmounts.foot + 2;
      y < CollageAmounts.height - 2;
      y += 1
    ) {
      expectInk(made, Offset(gap, y), AppColors.light.surface, 'at $y');
    }
  });
}
