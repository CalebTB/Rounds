import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show clampDouble;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import 'collage_layout.dart';

/// The words on a collage: the event's name, its day under it, and the
/// mark at the end of the line.
@immutable
class CollageWords {
  const CollageWords({required this.title, required this.mark, this.day});

  final String title;

  /// "October 17, 2026", or null for an event with no day yet.
  final String? day;

  /// The wordmark (`AppConfig.wordmark`).
  final String mark;

  @override
  bool operator ==(Object other) =>
      other is CollageWords &&
      other.title == title &&
      other.day == day &&
      other.mark == mark;

  @override
  int get hashCode => Object.hash(title, day, mark);
}

/// The colours a collage is drawn in: the light theme's whatever the
/// phone's setting, since it is a picture on its way to someone else
/// (V2CollageGrid wraps it in `data-theme="light"`).
abstract final class CollageInk {
  static const _colors = AppColors.light;

  static Color get text => _colors.text;
  static Color get textMuted => _colors.textMuted;

  /// The white edge of a print.
  static Color get edge => _colors.surface;

  /// Where a photo hasn't loaded.
  static Color get empty => _colors.fill;

  static List<BoxShadow> get shadow => AppShadows.light.shadowControl;

  /// What the photos lie on: `surface`, and `fill` under prints, so their
  /// white edges show. [prints] runs from one to the other.
  static Color ground(double prints) =>
      Color.lerp(_colors.surface, _colors.fill, prints)!;
}

/// Draws the line under the photos, on a [canvas] of
/// `CollageAmounts.width` by `CollageAmounts.height`: the event's name over
/// its day, and the mark at the end.
///
/// The words are part of the picture, so they don't follow the phone's
/// text size: everyone it is sent to sees the same one. A name too long
/// for its room ends in "…". [font] is the app's own text style
/// (`DefaultTextStyle`), which a canvas doesn't have by itself.
void drawCollageWords(
  Canvas canvas,
  CollageWords words, {
  required TextStyle font,
  required TextDirection direction,
}) {
  TextPainter laid(String text, TextStyle style, Color ink, double room) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: font.merge(style).copyWith(color: ink),
        ),
        textDirection: direction,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: room);

  const start = CollageAmounts.margin;
  const end = CollageAmounts.width - CollageAmounts.margin;
  const middle = CollageAmounts.height - CollageAmounts.foot / 2;
  final mark = laid(
    words.mark,
    AppTextStyles.wordmarkSm,
    CollageInk.text,
    end - start,
  );
  final room = end - start - mark.width - AppSpacing.space3;
  final title = laid(
    words.title,
    AppTextStyles.calloutStrong,
    CollageInk.text,
    room,
  );
  final day = words.day;
  final under = day == null
      ? null
      : laid(day, AppTextStyles.caption, CollageInk.textMuted, room);
  final top = middle - (title.height + (under?.height ?? 0)) / 2;
  final rtl = direction == TextDirection.rtl;
  double from(TextPainter line) => rtl ? end - line.width : start;
  title.paint(canvas, Offset(from(title), top));
  under?.paint(canvas, Offset(from(under), top + title.height));
  mark.paint(
    canvas,
    Offset(rtl ? start : end - mark.width, middle - mark.height / 2),
  );
  for (final line in [mark, title, ?under]) {
    line.dispose();
  }
}

/// Draws one photo of a collage where [piece] says: [photo] filling its
/// box from the middle, as every photo tile does, or `fill` while there is
/// none.
void drawCollagePiece(Canvas canvas, CollagePiece piece, ui.Image? photo) {
  if (piece.shown <= 0) return;
  final box = Rect.fromCenter(
    center: Offset.zero,
    width: piece.box.width,
    height: piece.box.height,
  );
  canvas
    ..save()
    ..translate(piece.box.center.dx, piece.box.center.dy)
    ..rotate(piece.lean);
  final fades = piece.shown < 1;
  if (fades) {
    canvas.saveLayer(
      null,
      Paint()..color = CollageInk.edge.withValues(alpha: piece.shown),
    );
  }
  final edge = piece.edge;
  if (edge > 0) {
    // The shadow comes in with the edge.
    final printed = clampDouble(edge / CollageAmounts.printEdge, 0, 1);
    for (final shadow in CollageInk.shadow) {
      canvas.drawRect(
        box.shift(shadow.offset).inflate(shadow.spreadRadius),
        Paint()
          ..color = shadow.color.withValues(alpha: shadow.color.a * printed)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blurSigma),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(piece.corner)),
      Paint()..color = CollageInk.edge,
    );
  }
  final inside = box.deflate(edge);
  canvas.clipRRect(
    RRect.fromRectAndRadius(inside, Radius.circular(piece.corner)),
  );
  if (photo == null) {
    canvas.drawRect(inside, Paint()..color = CollageInk.empty);
  } else {
    paintImage(
      canvas: canvas,
      rect: inside,
      image: photo,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
  }
  if (fades) canvas.restore();
  canvas.restore();
}
