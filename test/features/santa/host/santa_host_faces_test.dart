// Host setup names the host "You", but every face is the person's own
// (MvpSantaPair: the host's tile reads "You" with "C" in Caleb's plum
// face): in Add a pair, in the pairs' rows and in Who's in. Here Sam
// hosts, first to join, so plum with "S".
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';

import 'host_kit.dart';

/// Sam's face, as the group gives it.
final AvatarColor _samColor = AvatarColor.forPerson(sam.id);

Finder _avatarsIn(Finder of) =>
    find.descendant(of: of, matching: find.byType(AppAvatar));

void main() {
  testWidgets('in Add a pair your tile reads You, with your own initial '
      'and colour in its face', (tester) async {
    await pumpHostSetup(tester, theSwap());
    await tester.tap(find.text(strings.santaHostAddPair));
    await tester.pumpAndSettle();

    final yours = find.ancestor(
      of: find.text(strings.santaHostYou),
      matching: find.byType(AppPersonTile),
    );
    expect(yours, findsOneWidget);
    final face = tester.widget<AppAvatar>(_avatarsIn(yours));
    expect(face.name, sam.firstName);
    expect(face.color, _samColor);
    expect(
      find.descendant(
        of: yours,
        matching: find.text(AppAvatar.initialOf('Sam')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: yours,
        matching: find.text(AppAvatar.initialOf(strings.santaHostYou)),
      ),
      findsNothing,
    );
    // Everyone else's tile is their name, with their initial.
    final jordans = find.ancestor(
      of: find.text(jordan.firstName),
      matching: find.byType(AppPersonTile),
    );
    expect(
      tester.widget<AppAvatar>(_avatarsIn(jordans)).name,
      jordan.firstName,
    );
  });

  testWidgets('a pair with you is "You and Jordan", with your own face', (
    tester,
  ) async {
    final santa = theSwap()
      ..pairs.clear()
      ..pairs.add(SantaPair(sam.id, jordan.id));
    await pumpHostSetup(tester, santa);
    final names = strings.santaHostPairNames(
      strings.santaHostYou,
      jordan.firstName,
    );
    expect(find.text(names), findsOneWidget);
    final stack = tester.widget<AppAvatarStack>(
      find.byWidgetPredicate(
        (widget) => widget is AppAvatarStack && widget.semanticLabel == names,
      ),
    );
    expect(
      {for (final face in stack.people) face.name},
      {sam.firstName, jordan.firstName},
    );
    expect(
      stack.people.firstWhere((face) => face.name == sam.firstName).color,
      _samColor,
    );
  });

  testWidgets("Who's in shows your own face, in and not yet answered", (
    tester,
  ) async {
    await pumpHostSetup(tester, theSwap());
    final inCount = strings.santaHostInCount(3);
    final stack = tester.widget<AppAvatarStack>(
      find.byWidgetPredicate(
        (widget) => widget is AppAvatarStack && widget.semanticLabel == inCount,
      ),
    );
    expect(stack.people.map((face) => face.name), contains(sam.firstName));
    expect(
      stack.people.map((face) => face.name),
      isNot(contains(strings.santaHostYou)),
    );
  });

  testWidgets("You haven't answered has your own face", (tester) async {
    final santa = theSwap()..answers.remove(sam.id);
    await pumpHostSetup(tester, santa);
    final row = find.text(strings.santaHostYouNotAnswered);
    expect(row, findsOneWidget);
    final face = tester.widget<AppAvatar>(
      find.descendant(
        of: find.ancestor(of: row, matching: find.byType(TextAndEnd)),
        matching: find.byType(AppAvatar),
      ),
    );
    expect(face.name, sam.firstName);
    expect(face.color, _samColor);
  });
}
