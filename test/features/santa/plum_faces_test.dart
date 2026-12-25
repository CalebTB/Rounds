// Every face shows on the plum match card (MvpSantaRevealed draws the
// face as a coloured avatar-lg circle on plum): a match whose own colour
// is plum, as Morgan's is in the test data, takes a 2px on-plum ring, as
// a face on the picked plum person tile does, and keeps their colour
// (Avatar README). Every other face is as the board draws it, without one.
// The drawing ring (Motion 24) stands on the screen's bg, where a plum
// face shows, so its faces take none.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/widgets/drawing_ring.dart';
import 'package:rounds/features/santa/widgets/popping_face.dart';
import 'package:rounds/features/santa/widgets/revealed_match.dart';

import '../../core/widgets/harness.dart';
import 'santa_widgets_kit.dart';

const AvatarPerson _morgan = (
  name: 'Morgan',
  color: AvatarColor.plum,
  photo: null,
  id: null,
);

/// The circle of the one face under [of]: its ground and its edge.
BoxDecoration _circleOf(WidgetTester tester, Finder of) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: find.descendant(
                      of: of,
                      matching: find.byType(PoppingFace),
                    ),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

Future<void> _pumpRevealed(WidgetTester tester, AvatarPerson person) =>
    pumpComponent(
      tester,
      RevealedMatch(person: person, landing: const AlwaysStoppedAnimation(1)),
    );

void main() {
  testWidgets('a plum match on the plum card is a plum circle with an '
      'on-plum ring', (tester) async {
    await _pumpRevealed(tester, _morgan);
    final circle = _circleOf(tester, find.byType(RevealedMatch));
    expect(circle.color, colors.memberPlum);
    final ring = (circle.border! as Border).top;
    expect(ring.color, colors.onPlum);
    expect(ring.width, Hairlines.ring);
    expect(ring.strokeAlign, BorderSide.strokeAlignOutside);
    expect(find.text('M'), findsOneWidget);
  });

  testWidgets('a mint match is drawn as the board draws Sam, no ring', (
    tester,
  ) async {
    await _pumpRevealed(tester, sam);
    final circle = _circleOf(tester, find.byType(RevealedMatch));
    expect(circle.color, colors.mint);
    expect(circle.border, isNull);
  });

  testWidgets('the ring grows with the face as it pops in', (tester) async {
    await pumpComponent(
      tester,
      RevealedMatch(
        person: _morgan,
        landing: const AlwaysStoppedAnimation(0.05),
      ),
    );
    final scale = tester.widget<PoppingFace>(find.byType(PoppingFace)).scale;
    expect(scale, inExclusiveRange(0, 1));
    // The ring is on the circle, inside the transform that grows it.
    final grown = find.ancestor(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            (widget.decoration as BoxDecoration).border != null,
      ),
      matching: find.byType(Transform),
    );
    expect(grown, findsWidgets);
  });

  testWidgets('the drawing ring stands on bg, so its plum faces take no '
      'ring', (tester) async {
    await pumpComponent(
      tester,
      DrawingRing(
        people: everyoneIn,
        looks: [
          for (final _ in everyoneIn) (scale: 1.0, shown: 1.0, plum: 0.0),
        ],
        turn: 0,
        open: 1,
      ),
    );
    final faces = find.byType(PoppingFace);
    expect(faces, findsNWidgets(everyoneIn.length));
    for (final face in tester.widgetList<PoppingFace>(faces)) {
      expect(face.ring, isNull);
    }
  });
}
