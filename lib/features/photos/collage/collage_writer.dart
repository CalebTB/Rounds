import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' show TextStyle;

import '../../../core/theme/collage_amounts.dart';
import '../data/photo_shrinker.dart';
import 'collage_drawing.dart';
import 'collage_layout.dart';

/// Makes a finished collage's file: [photos], in the order they were
/// picked, laid out by [layout] over [words], as a JPEG.
///
/// It is the one the maker shows, drawn again at the size it is shared at,
/// never a picture of the screen: square corners, whatever is moving on
/// the screen, and as sharp as the photos are.
typedef CollageWriter =
    Future<Uint8List> Function({
      required CollageLayout layout,
      required List<ui.Image> photos,
      required CollageWords words,
      required TextStyle font,
      required ui.TextDirection direction,
    });

/// What the maker makes its file with; a test puts its own here.
final collageWriterProvider = Provider<CollageWriter>((ref) => writeCollage);

/// Draws it and writes the JPEG away from the screen's thread.
Future<Uint8List> writeCollage({
  required CollageLayout layout,
  required List<ui.Image> photos,
  required CollageWords words,
  required TextStyle font,
  required ui.TextDirection direction,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..scale(
      CollageAmounts.sharedWidth / CollageAmounts.width,
      CollageAmounts.sharedHeight / CollageAmounts.height,
    )
    ..drawColor(
      CollageInk.ground(layout == CollageLayout.prints ? 1 : 0),
      ui.BlendMode.src,
    );
  final pieces = collagePieces(layout, photos.length);
  for (var i = 0; i < pieces.length; i++) {
    drawCollagePiece(canvas, pieces[i], photos[i]);
  }
  drawCollageWords(canvas, words, font: font, direction: direction);
  // Everything is drawn by here, so the photos may go while it is written.
  final picture = recorder.endRecording();
  final ui.Image drawn;
  try {
    drawn = await picture.toImage(
      CollageAmounts.sharedWidth,
      CollageAmounts.sharedHeight,
    );
  } finally {
    picture.dispose();
  }
  final ByteData pixels;
  try {
    pixels = (await drawn.toByteData())!;
  } finally {
    drawn.dispose();
  }
  return _writeAway(pixels);
}

/// Apart, so the other isolate is handed the pixels and nothing else.
Future<Uint8List> _writeAway(ByteData pixels) =>
    Isolate.run(() => _jpeg(pixels));

Uint8List _jpeg(ByteData pixels) => img.encodeJpg(
  img.Image.fromBytes(
    width: CollageAmounts.sharedWidth,
    height: CollageAmounts.sharedHeight,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
  ),
  quality: photoQuality,
);
