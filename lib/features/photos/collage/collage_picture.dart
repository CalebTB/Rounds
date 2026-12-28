import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'collage_drawing.dart';
import 'collage_layout.dart';

/// A photo in a collage: its id, and its picture once it has loaded.
typedef CollagePhoto = ({String id, ui.Image? image});

/// The collage as it will be shared (V2CollageGrid, V2CollageBig,
/// V2CollagePrints, V2CollageSix), as large as its room lets it be, always
/// in the light theme's colours.
///
/// Motion 58 · Making a collage: a new layout moves every photo to its new
/// place on Settle in `durationBase`, prints leaning and gaining their
/// white edge as they land. The name, the day and the mark never move or
/// change size. With Reduce Motion on the layouts crossfade.
class CollagePicture extends StatefulWidget {
  const CollagePicture({
    super.key,
    required this.layout,
    required this.photos,
    required this.words,
    required this.semanticLabel,
    this.photosAway = false,
  });

  final CollageLayout layout;

  /// In the order they were picked.
  final List<CollagePhoto> photos;
  final CollageWords words;
  final String semanticLabel;

  /// Whether the photos are drawn elsewhere for now, on their way between
  /// here and the grid they were picked from.
  final bool photosAway;

  @override
  State<CollagePicture> createState() => CollagePictureState();
}

/// Says where the photos are on screen ([onScreen]), for them to fly to
/// and from.
class CollagePictureState extends State<CollagePicture>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: ReduceMotion.behavior,
  );
  late _Spread _to = _Spread.of(widget);
  late _Spread _from = _to;
  bool _crossfades = false;

  /// The photos' places in the whole screen's coordinates, by photo id, or
  /// none before it has been laid out.
  Map<String, CollagePiece> onScreen() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return const {};
    final at = box.localToGlobal(Offset.zero);
    final scale = box.size.width / CollageAmounts.width;
    return {
      for (final (id, piece) in _spreadNow().pieces)
        id: piece.placed(at, scale),
    };
  }

  _Spread _spreadNow() => _crossfades
      ? _to
      : _Spread.lerp(
          _from,
          _to,
          AppEasing.easeSettle.transform(_move.value),
          _groundAt(_move.value),
        );

  /// The ground changes colour faster than the photos move
  /// (Motion 58, `background var(--duration-fast)`).
  double _groundAt(double t) => _crossfades
      ? MotionPlan.fade.curve.transform(t)
      : AppEasing.easeSettle.transform(
          clampDouble(
            t *
                AppDurations.durationBase.inMicroseconds /
                AppDurations.durationFast.inMicroseconds,
            0,
            1,
          ),
        );

  @override
  void didUpdateWidget(CollagePicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    final to = _Spread.of(widget);
    if (to.sameAs(_to)) return;
    _from = _spreadNow();
    _to = to;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    _crossfades = plan.crossfade;
    _move
      ..duration = plan.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = {for (final photo in widget.photos) photo.id: photo.image};
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: AspectRatio(
        aspectRatio: CollageAmounts.width / CollageAmounts.height,
        child: AnimatedBuilder(
          animation: _move,
          builder: (context, words) => DecoratedBox(
            decoration: BoxDecoration(
              color: CollageInk.ground(
                ui.lerpDouble(
                  _from.prints,
                  _to.prints,
                  _groundAt(_move.value),
                )!,
              ),
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
              boxShadow: CollageInk.shadow,
            ),
            child: CustomPaint(
              foregroundPainter: _PhotosPainter(
                spreads: widget.photosAway
                    ? const []
                    : _crossfades
                    ? [
                        (_from, 1 - _groundAt(_move.value)),
                        (_to, _groundAt(_move.value)),
                      ]
                    : [(_spreadNow(), 1)],
                photos: photos,
              ),
              child: words,
            ),
          ),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _WordsPainter(
                widget.words,
                font: DefaultTextStyle.of(context).style,
                direction: Directionality.of(context),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every photo's place in one layout, and how far the ground is a print's.
@immutable
class _Spread {
  const _Spread(this.pieces, this.prints);

  factory _Spread.of(CollagePicture collage) {
    final pieces = collage.photos.isEmpty
        ? const <CollagePiece>[]
        : collagePieces(collage.layout, collage.photos.length);
    return _Spread([
      for (var i = 0; i < pieces.length; i++) (collage.photos[i].id, pieces[i]),
    ], collage.layout == CollageLayout.prints ? 1 : 0);
  }

  final List<(String, CollagePiece)> pieces;
  final double prints;

  bool sameAs(_Spread other) =>
      other.prints == prints &&
      listEquals(
        [for (final (id, piece) in pieces) (id, piece.box)],
        [for (final (id, piece) in other.pieces) (id, piece.box)],
      );

  /// Between [a] and [b], in [b]'s order: a photo that wasn't in [a] is in
  /// its place already.
  static _Spread lerp(_Spread a, _Spread b, double t, double ground) {
    final was = {for (final (id, piece) in a.pieces) id: piece};
    return _Spread([
      for (final (id, piece) in b.pieces)
        (id, CollagePiece.lerp(was[id] ?? piece, piece, t)),
    ], ui.lerpDouble(a.prints, b.prints, ground)!);
  }
}

class _WordsPainter extends CustomPainter {
  const _WordsPainter(
    this.words, {
    required this.font,
    required this.direction,
  });

  final CollageWords words;
  final TextStyle font;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / CollageAmounts.width);
    drawCollageWords(canvas, words, font: font, direction: direction);
  }

  @override
  bool shouldRepaint(_WordsPainter old) =>
      old.words != words || old.font != font || old.direction != direction;
}

class _PhotosPainter extends CustomPainter {
  const _PhotosPainter({required this.spreads, required this.photos});

  /// Each with how much of it shows.
  final List<(_Spread, double)> spreads;
  final Map<String, ui.Image?> photos;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / CollageAmounts.width);
    for (final (spread, shown) in spreads) {
      for (final (id, piece) in spread.pieces) {
        drawCollagePiece(canvas, piece.showing(shown), photos[id]);
      }
    }
  }

  @override
  bool shouldRepaint(_PhotosPainter old) =>
      !listEquals(old.spreads, spreads) || !mapEquals(old.photos, photos);
}
