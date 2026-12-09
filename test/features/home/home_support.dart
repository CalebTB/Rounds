// What the Home tests share: the people, a crew with one group, and ways
// to find the parts of Home.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

/// The group's name on the boards.
const usuals = 'The Usuals';

/// A crew in memory whose reads of a group can be held, or made to fail,
/// on their own, while the setup gate's look-up still lands.
class HomeCrew extends FakeCrewRepository {
  HomeCrew({required super.caller, super.people});

  /// While set, each read of a group waits on it.
  Completer<void>? groupHold;

  @override
  Future<CrewGroup> group(String groupId) async {
    await groupHold?.future;
    return super.group(groupId);
  }
}

/// [auth]'s person signed in, in "The Usuals" with [members], the first of
/// them its owner, in that join order. Returns the crew and the group's id.
({HomeCrew crew, String groupId}) groupOf(
  FakeAuth auth,
  List<TestPerson> members, {
  String name = usuals,
  Map<String, FakePerson>? people,
}) {
  final crew = HomeCrew(caller: () => auth.current?.id, people: people);
  final id = crew.addGroup(
    name: name,
    members: [for (final person in members) person.id],
  );
  return (crew: crew, groupId: id);
}

/// [auth]'s person, Sam, owning a group named [name] with [friends] more:
/// the other test people in the seed's order, then, past the six of them,
/// made-up friends, for a group bigger than the seven.
({HomeCrew crew, String groupId}) groupWithFriends(
  FakeAuth auth,
  int friends, {
  String name = usuals,
}) {
  final others = testPeople.skip(1).take(friends).toList();
  final madeUp = [
    for (var i = others.length; i < friends; i++)
      TestPerson(id: 'friend-$i', firstName: 'Friend $i', email: ''),
  ];
  return groupOf(
    auth,
    [sam, ...others, ...madeUp],
    name: name,
    people: {
      ...fakePeople,
      for (final person in madeUp)
        person.id: (firstName: person.firstName, birthMonth: 5, birthDay: 20),
    },
  );
}

/// [text] on Home's page, under its top bar: the group's name in the
/// selector, which shows with one group too (Caleb, Dec 8), isn't counted.
Finder onHome(String text) => find.descendant(
  of: find.descendant(
    of: find.byType(HomeScreen),
    matching: find.byType(LoadView),
  ),
  matching: find.text(text),
);

/// The button labelled [label]. Its two faces (at rest and working) both
/// carry the label, so it is found once through either.
Finder buttonNamed(String label) => find.widgetWithText(AppButton, label).first;

/// The button labelled [label] as built.
AppButton buttonOf(WidgetTester tester, String label) =>
    tester.widget<AppButton>(buttonNamed(label));

/// The ground and the words' colour the button labelled [label] is
/// painted in: what is on screen, whatever its tone.
({Color? ground, Color? ink}) paintOf(WidgetTester tester, String label) {
  final button = buttonNamed(label);
  final pill = tester.widget<DecoratedBox>(
    find.descendant(of: button, matching: find.byType(DecoratedBox)).first,
  );
  final words = tester.widget<Text>(
    find.descendant(of: button, matching: find.text(label)).first,
  );
  return (
    ground: (pill.decoration as BoxDecoration).color,
    ink: words.style?.color,
  );
}

/// When [block] starts to rise, from the moment it was built.
Duration startOf(RiseIn block) =>
    block.after + AppDurations.durationStagger * block.order;
