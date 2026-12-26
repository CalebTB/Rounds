import 'dart:math' as math;
import 'dart:ui';

import '../../../core/theme/photo_open_amounts.dart';

/// Where the open photo rests (V2PhotoOpen, V2PhotoWide).
abstract final class PhotoRest {
  /// The box of a photo [aspect] wide for its height, whole and in the
  /// middle of [room]: as wide as the room, or as tall when that comes
  /// first.
  static Rect box(Rect room, double aspect) {
    var width = math.max(0.0, room.width);
    var height = width / aspect;
    final most = math.max(0.0, room.height);
    if (height > most) {
      height = most;
      width = height * aspect;
    }
    return Rect.fromCenter(center: room.center, width: width, height: height);
  }
}

/// Where the open photo is while a finger pulls it down (Motion 53,
/// "Pulled, it follows and gets smaller").
abstract final class PhotoPull {
  /// The photo's box, pulled [drag] from its place [full] on a screen
  /// [screenHeight] tall: it comes with the finger, smaller the further
  /// down it goes. Pushed up it barely follows.
  static Rect box(Rect full, Offset drag, double screenHeight) {
    final down = math.max(0.0, drag.dy);
    final reach = screenHeight * PhotoOpenAmounts.pullReach;
    final scale =
        1 - PhotoOpenAmounts.pullShrink * (1 - math.exp(-down / reach));
    final dy = drag.dy > 0 ? drag.dy : drag.dy * PhotoOpenAmounts.pullUpShare;
    return Rect.fromCenter(
      center: full.center + Offset(drag.dx, dy),
      width: full.width * scale,
      height: full.height * scale,
    );
  }

  /// How much of the dark ground is left: the screen under shows through
  /// more the further the photo is pulled.
  static double dim(Offset drag, double screenHeight) {
    final down = math.max(0.0, drag.dy);
    final reach = screenHeight * PhotoOpenAmounts.pullReach;
    return math.max(PhotoOpenAmounts.pullDimLeast, 1 - down / reach);
  }

  /// Whether a pull let go [drag] from its start, moving at [velocity]
  /// points a second, closes the photo: far enough, or flicked down. A
  /// short, slow pull settles back.
  static bool closes(Offset drag, Offset velocity) =>
      drag.dy > PhotoOpenAmounts.pullCloses ||
      (drag.dy > PhotoOpenAmounts.flickCloses &&
          velocity.dy > PhotoOpenAmounts.flickSpeed);
}

/// The photo's way home to its tile (Motion 53, "Let go, it carries on to
/// its tile"): one curve from wherever it is, at the speed it has. It
/// keeps the finger's speed and direction and bends into the tile, with
/// no stop and no step back to full size. Close takes the same way from
/// full size, in a straight line.
class PhotoLanding {
  /// From [from], where the photo is as it is let go with the dark ground
  /// at [dimFrom], moving at [velocity] points a second, over [length].
  PhotoLanding({
    required this.from,
    required this.dimFrom,
    Offset velocity = Offset.zero,
    required Duration length,
  }) : _carry = velocity == Offset.zero
           ? null
           : Offset(_capped(velocity.dx, length), _capped(velocity.dy, length));

  final Rect from;
  final double dimFrom;

  /// How far the curve first heads the finger's way; null from rest.
  final Offset? _carry;

  static double _capped(double speed, Duration length) {
    final seconds = length.inMicroseconds / Duration.microsecondsPerSecond;
    return (speed * seconds * PhotoOpenAmounts.landCarry).clamp(
      -PhotoOpenAmounts.landCarryMost,
      PhotoOpenAmounts.landCarryMost,
    );
  }

  /// The photo's box at share [t] of the way's time, 0 to 1, landing on
  /// [tile], which may have moved since.
  Rect boxAt(double t, Rect tile) {
    final u = PhotoOpenAmounts.landEase(t);
    final a = from.center;
    final z = tile.center;
    final carry = _carry;
    final bend = carry == null ? Offset.lerp(a, z, 0.5)! : a + carry;
    final q = 1 - u;
    final centre = a * (q * q) + bend * (2 * q * u) + z * (u * u);
    return Rect.fromCenter(
      center: centre,
      width: lerpDouble(from.width, tile.width, u)!,
      height: lerpDouble(from.height, tile.height, u)!,
    );
  }

  /// How much of the dark ground is left at share [t]: gone before the
  /// photo lands.
  double dimAt(double t) =>
      dimFrom *
      math.max(
        0.0,
        1 - PhotoOpenAmounts.landEase(t) * PhotoOpenAmounts.landDimRate,
      );
}
