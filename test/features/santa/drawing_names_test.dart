// Motion 24 · Drawing names: the faces pop onto a ring one by one and it
// turns half a turn each beat until the server answers, one beat at least.
// Done: every face turns plum, then the ring closes, and the screen is
// told. Failed: the screen is told at once. With Reduce Motion on nothing
// moves or scales, and the crossfades keep their length.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/santa/widgets/drawing_names.dart';
import 'package:rounds/features/santa/widgets/drawing_ring.dart';
import 'package:rounds/features/santa/widgets/popping_face.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show strings;
import '../../support/reachable.dart' show paintedOpacity;
import 'santa_widgets_kit.dart';

const _fast = AppDurations.durationFast;
const _stagger = AppDurations.durationStagger;
const _beat = AppDurations.durationLoader;

List<PoppingFace> facesOf(WidgetTester tester) =>
    tester.widgetList<PoppingFace>(find.byType(PoppingFace)).toList();

/// Where each face sits, from the ring's middle.
List<Offset> placesOf(WidgetTester tester) {
  final middle = tester.getCenter(find.byType(DrawingRing));
  return [
    for (final element in find.byType(PoppingFace).evaluate())
      tester.getCenter(find.byWidget(element.widget)) - middle,
  ];
}

DrawHostState hostOf(WidgetTester tester) =>
    tester.state<DrawHostState>(find.byType(DrawHost));

/// The pops end the last face's durationFast after it starts.
Duration get enterLength => _fast * 2 + _stagger * (everyoneIn.length - 1);

void main() {
  testWidgets('the faces pop onto the ring one by one, with the words', (
    tester,
  ) async {
    await pumpComponent(tester, const DrawHost());
    expect(facesOf(tester).map((f) => f.scale), everyElement(0));
    expect(paintedOpacity(tester, find.text(strings.santaDrawingNames)), 0);
    // The first face starts after durationFast, the next a stagger later.
    await tester.pump(_fast + _fast ~/ 2);
    final faces = facesOf(tester);
    expect(faces.first.scale, greaterThan(0));
    expect(faces.last.scale, 0);
    await tester.pump(enterLength);
    expect(facesOf(tester).map((f) => f.scale), everyElement(1));
    expect(facesOf(tester).map((f) => f.plum), everyElement(0));
    expect(paintedOpacity(tester, find.text(strings.santaDrawingNames)), 1);
    for (final place in placesOf(tester)) {
      expect(place.distance, closeTo(MotionAmounts.drawRingRadius, 0.01));
    }
  });

  testWidgets('the ring turns half a turn each beat while the server draws', (
    tester,
  ) async {
    await pumpComponent(tester, const DrawHost());
    final start = placesOf(tester).first;
    expect(start.dx, closeTo(0, 0.01));
    expect(start.dy, lessThan(0));
    await tester.pump(_beat ~/ 2);
    expect(placesOf(tester).first.dx, greaterThan(0));
    await tester.pump(_beat ~/ 2);
    final half = placesOf(tester).first;
    expect(half.dx, closeTo(0, 0.01));
    expect(half.dy, closeTo(MotionAmounts.drawRingRadius, 0.01));
    // And on, for as long as there is no answer.
    await tester.pump(_beat * 5);
    expect(hostOf(tester).settled, isEmpty);
    expect(facesOf(tester).map((f) => f.plum), everyElement(0));
  });

  testWidgets('a quick answer still waits one beat, then every face turns '
      'plum and the ring closes', (tester) async {
    await pumpComponent(tester, const DrawHost());
    await tester.pump(_fast);
    hostOf(tester).answer(DrawOutcome.done);
    await tester.pump(_beat - _fast);
    expect(facesOf(tester).map((f) => f.plum), everyElement(0));
    await stepPast(tester);
    await tester.pump(_fast ~/ 2);
    final faces = facesOf(tester);
    expect(faces.first.plum, greaterThan(0));
    expect(faces.last.plum, 0);
    // Every face is plum before the ring starts to close.
    await tester.pump(_stagger * everyoneIn.length + _fast ~/ 2);
    expect(facesOf(tester).map((f) => f.plum), everyElement(1));
    expect(
      placesOf(tester).first.distance,
      closeTo(MotionAmounts.drawRingRadius, 0.01),
    );
    expect(hostOf(tester).settled, isEmpty);
    await tester.pump(AppDurations.durationBase);
    await stepPast(tester);
    for (final place in placesOf(tester)) {
      expect(place.distance, closeTo(0, 0.01));
    }
    expect(hostOf(tester).settled, [DrawOutcome.done]);
    await tester.pumpAndSettle();
    expect(hostOf(tester).settled, [DrawOutcome.done]);
  });

  testWidgets('an answer mid-beat waits for the beat to end', (tester) async {
    await pumpComponent(tester, const DrawHost());
    await frames(tester, _beat + _beat ~/ 3);
    hostOf(tester).answer(DrawOutcome.done);
    await frames(tester, _beat ~/ 3);
    expect(facesOf(tester).map((f) => f.plum), everyElement(0));
    await frames(tester, _beat ~/ 3 + _beat ~/ 10);
    expect(facesOf(tester).first.plum, greaterThan(0));
    await tester.pumpAndSettle();
    expect(hostOf(tester).settled, [DrawOutcome.done]);
  });

  testWidgets('a failed draw tells the screen at the beat, faces as they are', (
    tester,
  ) async {
    await pumpComponent(tester, const DrawHost());
    hostOf(tester).answer(DrawOutcome.failed);
    await tester.pump(_beat ~/ 2);
    expect(hostOf(tester).settled, isEmpty);
    await tester.pump(_beat ~/ 2);
    await stepPast(tester);
    expect(hostOf(tester).settled, [DrawOutcome.failed]);
    expect(facesOf(tester).map((f) => f.plum), everyElement(0));
    for (final place in placesOf(tester)) {
      expect(place.distance, closeTo(MotionAmounts.drawRingRadius, 0.01));
    }
    await tester.pumpAndSettle();
    expect(hostOf(tester).settled, [DrawOutcome.failed]);
  });

  testWidgets('with Reduce Motion on nothing moves or scales, and the fades '
      'keep durationFast', (tester) async {
    phoneReducesMotion(tester);
    await pumpComponent(tester, const DrawHost(), reduceMotion: true);
    final places = placesOf(tester);
    expect(facesOf(tester).map((f) => f.scale), everyElement(1));
    await tester.pump(_fast ~/ 2);
    expect(facesOf(tester).first.shown, inExclusiveRange(0, 1));
    await tester.pump(_fast ~/ 2);
    expect(facesOf(tester).map((f) => f.shown), everyElement(1));
    hostOf(tester).answer(DrawOutcome.done);
    await tester.pump(_beat - _fast);
    expect(placesOf(tester), places);
    await stepPast(tester);
    await tester.pump(_fast ~/ 2);
    expect(
      facesOf(tester).map((f) => f.plum),
      everyElement(inExclusiveRange(0, 1)),
    );
    expect(hostOf(tester).settled, isEmpty);
    await tester.pump(_fast ~/ 2);
    await stepPast(tester);
    expect(facesOf(tester).map((f) => f.plum), everyElement(1));
    expect(placesOf(tester), places);
    expect(facesOf(tester).map((f) => f.scale), everyElement(1));
    expect(hostOf(tester).settled, [DrawOutcome.done]);
  });

  testWidgets('every face starts in its own colour, with its initial', (
    tester,
  ) async {
    await pumpComponent(tester, const DrawHost());
    await tester.pump(enterLength);
    for (final person in everyoneIn) {
      expect(find.text(person.name.characters.first), findsWidgets);
    }
    expect(paintedIn(colors.coral), findsOneWidget);
  });
}
