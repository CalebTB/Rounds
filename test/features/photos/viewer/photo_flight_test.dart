// Where the open photo is, frame by frame (Motion 53 · A photo opens,
// Motion 55 · Save, menu and remove): its place at rest, under a finger,
// and on its way home to its tile.
import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/photo_open_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/photos/viewer/photo_flight.dart';
import 'package:rounds/features/photos/viewer/photo_stage.dart';

const _room = Rect.fromLTWH(0, 91, 390, 600);
const _full = Rect.fromLTWH(0, 244.75, 390, 292.5);
const _tile = Rect.fromLTWH(2, 300, 128, 128);
const _screen = 844.0;

PhotoStage _stage({
  AnimationStatus status = AnimationStatus.completed,
  double run = 1,
  bool still = false,
  Rect? tile = _tile,
  Offset? pull,
  ({Rect box, double dim})? letGo,
  double settled = 0,
  PhotoLeaving? leaving,
  PhotoLanding? landing,
}) => PhotoStage.at(
  status: status,
  run: run,
  still: still,
  full: _full,
  tile: tile,
  screenHeight: _screen,
  pull: pull,
  letGo: letGo,
  settled: settled,
  leaving: leaving,
  landing: landing,
);

void main() {
  group('at rest', () {
    test('a wide photo is as wide as the room, in its middle', () {
      expect(PhotoRest.box(_room, 4 / 3), _full);
    });

    test('a tall photo is as tall as the room', () {
      final box = PhotoRest.box(_room, 1 / 2);
      expect(box.height, 600);
      expect(box.width, 300);
      expect(box.center, _room.center);
    });

    test('no room at all leaves no photo, and no error', () {
      final box = PhotoRest.box(const Rect.fromLTWH(0, 300, 320, -40), 4 / 3);
      expect(box.size, Size.zero);
    });
  });

  group('pulled', () {
    test('it comes with the finger and gets smaller the further down', () {
      final near = PhotoPull.box(_full, const Offset(10, 60), _screen);
      final far = PhotoPull.box(_full, const Offset(10, 300), _screen);
      expect(
        (near.center - _full.center - const Offset(10, 60)).distance,
        closeTo(0, 0.001),
      );
      expect(
        (far.center - _full.center - const Offset(10, 300)).distance,
        closeTo(0, 0.001),
      );
      expect(near.width, lessThan(_full.width));
      expect(far.width, lessThan(near.width));
      // Never smaller than the board's least, however far.
      final most = PhotoPull.box(_full, const Offset(0, 5000), _screen);
      expect(
        most.width,
        closeTo(_full.width * (1 - PhotoOpenAmounts.pullShrink), 0.01),
      );
      expect(near.width / near.height, closeTo(4 / 3, 0.0001));
    });

    test('pushed up it barely follows, at full size', () {
      final up = PhotoPull.box(_full, const Offset(0, -100), _screen);
      expect(up.size, _full.size);
      expect(
        up.center.dy,
        _full.center.dy - 100 * PhotoOpenAmounts.pullUpShare,
      );
    });

    test('the screen under shows through more, never wholly', () {
      expect(PhotoPull.dim(Offset.zero, _screen), 1);
      expect(PhotoPull.dim(const Offset(0, -80), _screen), 1);
      expect(PhotoPull.dim(const Offset(0, 210), _screen), closeTo(0.5, 0.001));
      expect(
        PhotoPull.dim(const Offset(0, 2000), _screen),
        PhotoOpenAmounts.pullDimLeast,
      );
    });

    test('far enough or flicked it closes; short and slow it stays', () {
      expect(PhotoPull.closes(const Offset(0, 91), Offset.zero), isTrue);
      expect(PhotoPull.closes(const Offset(0, 90), Offset.zero), isFalse);
      expect(
        PhotoPull.closes(const Offset(0, 21), const Offset(0, 501)),
        isTrue,
      );
      expect(
        PhotoPull.closes(const Offset(0, 21), const Offset(0, 500)),
        isFalse,
      );
      expect(
        PhotoPull.closes(const Offset(0, 20), const Offset(0, 900)),
        isFalse,
      );
      expect(PhotoPull.closes(const Offset(0, -200), Offset.zero), isFalse);
    });
  });

  group('home to its tile', () {
    const length = AppDurations.durationBase;

    test('it starts where it was let go and ends on the tile', () {
      const from = Rect.fromLTWH(60, 420, 280, 210);
      final way = PhotoLanding(
        from: from,
        dimFrom: 0.6,
        velocity: const Offset(120, 900),
        length: length,
      );
      expect(way.boxAt(0, _tile), from);
      expect(way.boxAt(1, _tile), _tile);
      expect(way.dimAt(0), 0.6);
      expect(way.dimAt(1), 0);
    });

    test('one move: it keeps going the finger\'s way first, never back to '
        'full size', () {
      const from = Rect.fromLTWH(60, 420, 280, 210);
      final way = PhotoLanding(
        from: from,
        dimFrom: 0.6,
        velocity: const Offset(0, 900),
        length: length,
      );
      // The tile is above where it was let go, and it was moving down: it
      // carries on down before it turns.
      expect(way.boxAt(0.05, _tile).center.dy, greaterThan(from.center.dy));
      var width = from.width;
      for (var step = 1; step <= 20; step++) {
        final box = way.boxAt(step / 20, _tile);
        expect(box.width, lessThanOrEqualTo(width), reason: 'step $step');
        width = box.width;
      }
    });

    test('a hard flick carries it no further than the board\'s most', () {
      const from = Rect.fromLTWH(60, 420, 280, 210);
      final soft = PhotoLanding(
        from: from,
        dimFrom: 1,
        velocity: const Offset(0, 4000),
        length: length,
      );
      final hard = PhotoLanding(
        from: from,
        dimFrom: 1,
        velocity: const Offset(0, 40000),
        length: length,
      );
      expect(hard.boxAt(0.3, _tile), soft.boxAt(0.3, _tile));
    });

    test('from rest, as Close goes, it is a straight line', () {
      final way = PhotoLanding(from: _full, dimFrom: 1, length: length);
      final half = way.boxAt(0.4, _tile).center;
      final whole = _tile.center - _full.center;
      final part = half - _full.center;
      // On the line: the two point the same way.
      expect(part.dx * whole.dy, closeTo(part.dy * whole.dx, 0.001));
    });

    test('the dark ground is clear before it lands', () {
      final way = PhotoLanding(from: _full, dimFrom: 1, length: length);
      expect(way.dimAt(0.8), 0);
      expect(way.boxAt(0.8, _tile), isNot(_tile));
    });

    test('it starts at speed and eases in', () {
      expect(PhotoOpenAmounts.landEase(0), 0);
      expect(PhotoOpenAmounts.landEase(1), 1);
      final early =
          PhotoOpenAmounts.landEase(0.1) - PhotoOpenAmounts.landEase(0);
      final late =
          PhotoOpenAmounts.landEase(1) - PhotoOpenAmounts.landEase(0.9);
      expect(early, greaterThan(late * 5));
    });
  });

  group('the frame', () {
    test('opening, the photo grows from its tile over the dark ground', () {
      final start = _stage(status: AnimationStatus.forward, run: 0);
      expect(start.flight, _tile);
      expect(start.ground, 0);
      expect(start.pages, 0);
      expect(start.hidesTile, isTrue);
      final mid = _stage(status: AnimationStatus.forward, run: 0.5);
      expect(mid.flight!.width, inExclusiveRange(_tile.width, _full.width));
      expect(mid.all, 1);
      final end = _stage(status: AnimationStatus.forward, run: 1);
      expect(end.flight, _full);
      expect(end.ground, 1);
    });

    test('open and at rest, the pages show the photo and its tile is '
        'covered', () {
      final rest = _stage();
      expect(rest.flight, isNull);
      expect((rest.pages, rest.ground, rest.all), (1, 1, 1));
      expect(rest.hidesTile, isTrue);
    });

    test('with no tile it fades in where it is', () {
      final mid = _stage(status: AnimationStatus.forward, run: 0.5, tile: null);
      expect(mid.flight, isNull);
      expect(mid.pages, 1);
      expect(mid.all, inExclusiveRange(0, 1));
      expect(mid.hidesTile, isFalse);
    });

    test('with Reduce Motion on nothing moves: it fades in and out', () {
      for (final status in [AnimationStatus.forward, AnimationStatus.reverse]) {
        final mid = _stage(status: status, run: 0.5, still: true);
        expect(mid.flight, isNull, reason: '$status');
        expect(mid.pagesScale, 1);
        expect(mid.all, inExclusiveRange(0, 1));
      }
      final pulled = _stage(still: true, pull: const Offset(0, 200));
      expect(pulled.flight, isNull);
      expect(pulled.ground, 1);
      final taken = _stage(
        status: AnimationStatus.reverse,
        run: 0.5,
        still: true,
        leaving: PhotoLeaving.taken,
      );
      expect(taken.pagesScale, 1);
    });

    test('pulled, the photo is under the finger and the ground clears', () {
      final pulled = _stage(pull: const Offset(0, 200));
      expect(
        pulled.flight,
        PhotoPull.box(_full, const Offset(0, 200), _screen),
      );
      expect(pulled.ground, PhotoPull.dim(const Offset(0, 200), _screen));
      expect(pulled.pages, 0);
    });

    test('a short pull settles back to its place', () {
      const letGo = (box: Rect.fromLTWH(20, 300, 340, 255), dim: 0.9);
      final start = _stage(letGo: letGo);
      expect(start.flight, letGo.box);
      expect(start.ground, 0.9);
      final end = _stage(letGo: letGo, settled: 1);
      expect(end.flight, _full);
      expect(end.ground, 1);
    });

    test('closing, it lands on its tile: from full size by Close and the '
        'phone\'s back, from where it was let go after a pull', () {
      final byBack = _stage(status: AnimationStatus.reverse, run: 1);
      expect(byBack.flight, _full);
      expect(byBack.ground, 1);
      final landed = _stage(status: AnimationStatus.reverse, run: 0);
      expect(landed.flight, _tile);
      expect(landed.ground, 0);
      expect(landed.all, 1);

      const from = Rect.fromLTWH(60, 420, 280, 210);
      final way = PhotoLanding(
        from: from,
        dimFrom: 0.5,
        length: AppDurations.durationBase,
      );
      final letGo = _stage(
        status: AnimationStatus.reverse,
        run: 1,
        leaving: PhotoLeaving.landing,
        landing: way,
      );
      // No step back to full size: the first frame is where the finger
      // left it.
      expect(letGo.flight, from);
      expect(letGo.ground, 0.5);
    });

    test('pulled away with no tile to go to, it fades where it was let '
        'go', () {
      const from = Rect.fromLTWH(60, 420, 280, 210);
      final mid = _stage(
        status: AnimationStatus.reverse,
        run: 0.5,
        tile: null,
        leaving: PhotoLeaving.fading,
        landing: PhotoLanding(
          from: from,
          dimFrom: 0.5,
          length: AppDurations.durationBase,
        ),
      );
      expect(mid.flight, from);
      expect(mid.all, inExclusiveRange(0, 1));
    });

    test('removed, it shrinks to the board\'s scale and fades', () {
      final start = _stage(
        status: AnimationStatus.reverse,
        run: 1,
        leaving: PhotoLeaving.taken,
      );
      expect((start.pagesScale, start.all), (1, 1));
      final end = _stage(
        status: AnimationStatus.reverse,
        run: 0,
        leaving: PhotoLeaving.taken,
      );
      expect(end.pagesScale, PhotoOpenAmounts.removedScale);
      expect(end.all, 0);
      expect(end.flight, isNull);
    });
  });
}
