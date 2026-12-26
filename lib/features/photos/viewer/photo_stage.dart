import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../../../core/theme/photo_open_amounts.dart';
import '../../../core/theme/theme.dart';
import 'photo_flight.dart';

/// How the open photo is leaving.
enum PhotoLeaving {
  /// Home to its tile, on one curve (Motion 53, "Let go, it carries on to
  /// its tile", and Close).
  landing,

  /// Fading where it is: with no tile to go to, and with Reduce Motion on.
  fading,

  /// Removed or reported: it shrinks and fades (Motion 55, "Remove").
  taken,
}

/// What the open photo's screen draws in one frame: where the photo is
/// and how much of everything shows (Motions 53 and 55).
@immutable
class PhotoStage {
  const PhotoStage({
    this.flight,
    this.ground = 1,
    this.pages = 1,
    this.pagesScale = 1,
    this.all = 1,
    this.hidesTile = false,
  });

  /// The photo's box while it is on its way: out of its tile, under a
  /// finger, back to its place or home. Null while it is in its page.
  final Rect? flight;

  /// How much of the dark ground shows, 0 to 1.
  final double ground;

  /// How much of the pages shows: nothing while the photo is on its way,
  /// drawn by itself in [flight].
  final double pages;

  /// The pages' scale, under 1 as a removed photo shrinks away.
  final double pagesScale;

  /// How much of the whole screen shows, for the fades.
  final double all;

  /// Whether the photo's tile on the screen under is covered, so the photo
  /// is in one place only: its tile is where it came from and where it is
  /// going.
  final bool hidesTile;

  /// The frame for a screen whose route is [status], [run] of the way in,
  /// with the photo's place [full] and its tile [tile] (null with none on
  /// screen).
  ///
  /// Open, it is under a finger [pull] from its place on a screen
  /// [screenHeight] tall, or [settled] of the way back to it from where a
  /// short pull [letGo] of it. Closing, it goes as [leaving] says: when
  /// nothing does, as the phone's own back, home to its tile if it has
  /// one. [landing] is the way home from a pull; without one it starts at
  /// [full]. [still] is Reduce Motion: nothing moves or scales, it fades.
  factory PhotoStage.at({
    required AnimationStatus status,
    required double run,
    required bool still,
    required Rect full,
    required Rect? tile,
    required double screenHeight,
    Offset? pull,
    ({Rect box, double dim})? letGo,
    double settled = 0,
    PhotoLeaving? leaving,
    PhotoLanding? landing,
  }) {
    const settle = AppEasing.easeSettle;
    final flies = tile != null && !still;
    switch (status) {
      case AnimationStatus.dismissed:
      case AnimationStatus.forward:
        final u = settle.transform(run);
        if (!flies) return PhotoStage(all: u);
        return PhotoStage(
          flight: Rect.lerp(tile, full, u),
          ground: u,
          pages: 0,
          hidesTile: true,
        );
      case AnimationStatus.reverse:
        final t = 1 - run;
        final gone = settle.transform(t);
        final how =
            leaving ?? (flies ? PhotoLeaving.landing : PhotoLeaving.fading);
        if (how == PhotoLeaving.taken) {
          return PhotoStage(
            pagesScale: still
                ? 1
                : lerpDouble(1, PhotoOpenAmounts.removedScale, gone)!,
            all: 1 - gone,
          );
        }
        if (how == PhotoLeaving.fading || tile == null) {
          return PhotoStage(
            flight: landing?.from,
            ground: landing?.dimFrom ?? 1,
            pages: landing == null ? 1 : 0,
            all: 1 - gone,
          );
        }
        final way =
            landing ??
            PhotoLanding(from: full, dimFrom: 1, length: Duration.zero);
        return PhotoStage(
          flight: way.boxAt(t, tile),
          ground: way.dimAt(t),
          pages: 0,
          hidesTile: true,
        );
      case AnimationStatus.completed:
        if (pull != null && !still) {
          return PhotoStage(
            flight: PhotoPull.box(full, pull, screenHeight),
            ground: PhotoPull.dim(pull, screenHeight),
            pages: 0,
            hidesTile: tile != null,
          );
        }
        if (letGo != null) {
          final back = settle.transform(settled);
          return PhotoStage(
            flight: Rect.lerp(letGo.box, full, back),
            ground: lerpDouble(letGo.dim, 1, back)!,
            pages: 0,
            hidesTile: tile != null,
          );
        }
        return PhotoStage(hidesTile: flies);
    }
  }
}
