// The Crew tab's Birthdays strip and the group's photo on its card
// (MvpCrew; Sprint 8: "The Crew tab gains the next three birthdays with
// countdowns", "A group photo set on one phone shows on another,
// everywhere the letter tile did").
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_birthday_card.dart';
import 'package:rounds/features/crew/crew_birthday_ground.dart';
import 'package:rounds/features/crew/group_mark.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/member/member_birthday_card.dart';
import 'package:rounds/features/member/member_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/router_path.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// Sam's group with friends of [people], Sam first and so its owner.
({FakeAuth auth, FakeCrewRepository crew, String groupId}) samWith(
  Map<String, FakePerson> people,
) {
  final auth = FakeAuth.signedInAs(sam);
  final crew = FakeCrewRepository(
    caller: () => auth.current?.id,
    people: {...fakePeople, ...people},
  );
  final groupId = crew.addGroup(
    name: 'The Usuals',
    members: [sam.id, ...people.keys],
  );
  return (auth: auth, crew: crew, groupId: groupId);
}

/// The strip's cards, left to right.
List<CrewBirthdayCard> cards(WidgetTester tester) => tester
    .widgetList<CrewBirthdayCard>(onCrew(find.byType(CrewBirthdayCard)))
    .toList();

/// The words on the card for [name], top to bottom.
List<String> wordsOn(WidgetTester tester, String name) {
  final card = onCrew(
    find.ancestor(of: find.text(name), matching: find.byType(CrewBirthdayCard)),
  );
  // Only what shows: not the unseen "Tomorrow" each card holds its room
  // with.
  return [
    for (final element
        in find
            .descendant(of: card, matching: find.byType(RichText))
            .evaluate())
      if (shown(tester, find.byElementPredicate((e) => e == element)))
        (element.widget as RichText).text.toPlainText(),
  ];
}

/// The ground of the tile for [name] (MvpCrew's compact tiles, Dec 8).
BoxDecoration groundOn(WidgetTester tester, String name) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: onCrew(
                      find.ancestor(
                        of: find.text(name),
                        matching: find.byType(CrewBirthdayGround),
                      ),
                    ),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

/// Whether the tile for [name] is the sunny one: `sunny-tint` with no
/// edge, where the others are `surface` with the `outline` edge.
bool sunnyOn(WidgetTester tester, String name) {
  final ground = groundOn(tester, name);
  if (ground.color == AppColors.light.sunnyTint) {
    expect(ground.border, isNull);
    return true;
  }
  expect(ground.color, AppColors.light.surface);
  expect(ground.border, Border.all(color: AppColors.light.outline));
  return false;
}

void main() {
  testWidgets('the next three birthdays among everyone, you included, '
      'soonest first, with how long until each and never a year', (
    tester,
  ) async {
    // Today is Sat, Nov 28, 2026. fakePeople: the nth test person is born
    // on month n, day 9 + n: Sam Jan 10, Jordan Feb 11, Alex Mar 12.
    await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
    await openCrew(tester);

    expect(onCrew(find.text(strings.birthdaysHeading)), findsOneWidget);
    expect(
      [for (final card in cards(tester)) card.birthday.member.id],
      [sam.id, jordan.id, testPeople[2].id],
    );
    expect(wordsOn(tester, 'Sam'), contains(strings.birthdayCountdown(43)));
    expect(strings.birthdayCountdown(43), 'in 43 days');
    // Yours says You, as your row does.
    expect(
      wordsOn(tester, strings.crewYou),
      contains(strings.birthdayCountdown(75)),
    );
    expect(wordsOn(tester, 'Alex'), contains(strings.birthdayCountdown(104)));
    // The day's year is only for its weekday; no year is ever written.
    expect(onCrew(find.textContaining('2027')), findsNothing);
    expect(onCrew(find.textContaining('2026')), findsNothing);
  });

  testWidgets('today and tomorrow say so; two on one day go by name; the '
      'next birthday\'s tile is sunny and the rest plain', (tester) async {
    final world = samWith({
      'cam': (firstName: 'Cam', birthMonth: 11, birthDay: 29),
      'bea': (firstName: 'Bea', birthMonth: 11, birthDay: 29),
      'ari': (firstName: 'Ari', birthMonth: 11, birthDay: 28),
      'dev': (firstName: 'Dev', birthMonth: 12, birthDay: 1),
    });
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    expect(
      [for (final card in cards(tester)) card.birthday.member.firstName],
      ['Ari', 'Bea', 'Cam'],
    );
    expect(wordsOn(tester, 'Ari'), contains(strings.birthdayCountdown(0)));
    expect(
      wordsOn(tester, 'Ari'),
      isNot(contains(strings.birthdayCountdown(1))),
    );
    expect(strings.birthdayCountdown(0), 'Today');
    expect(wordsOn(tester, 'Bea'), contains(strings.birthdayCountdown(1)));
    expect(strings.birthdayCountdown(1), 'Tomorrow');
    expect(sunnyOn(tester, 'Ari'), isTrue);
    expect(sunnyOn(tester, 'Bea'), isFalse);
    expect(sunnyOn(tester, 'Cam'), isFalse);

    // The date line: the month and day, and the face at its end.
    final ari = onCrew(
      find.ancestor(
        of: find.text('Ari'),
        matching: find.byType(CrewBirthdayCard),
      ),
    );
    expect(
      find.descendant(
        of: ari,
        matching: find.text(strings.crewBirthdayDate(DateTime(2000, 11, 28))),
      ),
      findsOneWidget,
    );
    final face = tester.widget<AppAvatar>(
      find.descendant(of: ari, matching: find.byType(AppAvatar)),
    );
    expect(face.size, AvatarSize.xs);
    expect(face.name, 'Ari');
    expect(
      tester.getCenter(find.byWidget(face)).dx,
      greaterThan(
        tester
            .getCenter(find.descendant(of: ari, matching: find.text('Ari')))
            .dx,
      ),
    );
  });

  testWidgets('two birthdays on the next day are both sunny', (tester) async {
    final world = samWith({
      'bea': (firstName: 'Bea', birthMonth: 12, birthDay: 3),
      'ari': (firstName: 'Ari', birthMonth: 12, birthDay: 3),
    });
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    expect(sunnyOn(tester, 'Ari'), isTrue);
    expect(sunnyOn(tester, 'Bea'), isTrue);
    expect(sunnyOn(tester, strings.crewYou), isFalse);
  });

  testWidgets('a Feb 29 birthday falls on Feb 28 in a year without one', (
    tester,
  ) async {
    final world = samWith({
      'leap': (firstName: 'Leah', birthMonth: 2, birthDay: 29),
    });
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    // Nov 28, 2026 to Feb 28, 2027.
    expect(wordsOn(tester, 'Leah'), contains(strings.birthdayCountdown(92)));
    final leah = cards(
      tester,
    ).firstWhere((card) => card.birthday.member.firstName == 'Leah');
    expect(leah.birthday.next.day.day, 28);
    // The row still says the day it is.
    expect(onCrew(find.text('Birthday Feb 29')), findsOneWidget);
  });

  testWidgets('a Feb 29 birthday is Feb 29 in a leap year', (tester) async {
    final world = samWith({
      'leap': (firstName: 'Leah', birthMonth: 2, birthDay: 29),
    });
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      clock: FakeClock(DateTime(2027, 11, 28, 12)),
    );
    await openCrew(tester);

    // Nov 28, 2027 to Feb 29, 2028.
    expect(wordsOn(tester, 'Leah'), contains(strings.birthdayCountdown(93)));
    final leah = cards(
      tester,
    ).firstWhere((card) => card.birthday.member.firstName == 'Leah');
    expect(leah.birthday.next.day.day, 29);
  });

  testWidgets('a friend\'s card opens their profile in the Crew tab; yours '
      'opens nothing', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
    await openCrew(tester);

    await tester.tap(onCrew(find.text(strings.crewYou)).first);
    await tester.pumpAndSettle();
    expect(find.byType(MemberScreen), findsNothing);

    await tester.tap(
      find.descendant(
        of: onCrew(find.byType(CrewBirthdayCard)),
        matching: find.text('Sam'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<MemberScreen>(find.byType(MemberScreen)).personId,
      sam.id,
    );
    expect(routerPath(tester), AppRoutes.crewMember(sam.id));
    expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
  });

  testWidgets('a screen reader hears each card as one line', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
    await openCrew(tester);

    expect(
      find.bySemanticsLabel(
        strings.crewBirthdayCountdownLabel(
          'Sam',
          DateTime(2027, 1, 10),
          strings.birthdayCountdown(43),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        strings.crewBirthdayYoursLabel(
          DateTime(2027, 2, 11),
          strings.birthdayCountdown(75),
        ),
      ),
      findsOneWidget,
    );
    expect(
      strings.crewBirthdayYoursLabel(DateTime(2027, 2, 11), 'in 75 days'),
      'Your birthday, Feb 11, in 75 days',
    );
    handle.dispose();
  });

  group('the group photo', () {
    testWidgets('the card shows the group\'s mark: the letter tile with no '
        'photo', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openCrew(tester);

      final mark = tester.widget<GroupMark>(
        find.descendant(
          of: onCrew(find.byType(GroupCard)),
          matching: find.byType(GroupMark),
        ),
      );
      expect(mark.photoPath, isNull);
      expect(mark.name, 'The Usuals');
      expect(
        find.descendant(
          of: onCrew(find.byType(GroupCard)),
          matching: find.byType(GroupLetterTile),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a photo set on another phone shows here once the group is '
        'read again', (tester) async {
      final auth = FakeAuth.signedInAs(jordan);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      );
      await pumpApp(tester, auth: auth, crew: crew);
      await openCrew(tester);

      final groupId = crew.groupOf(jordan.id)!;
      crew.setPhotoElsewhere(groupId, '$groupId/photo-1.jpg');
      await pullDown(tester);
      await tester.pumpAndSettle();

      final card = onCrew(find.byType(GroupCard));
      final mark = tester.widget<GroupMark>(
        find.descendant(of: card, matching: find.byType(GroupMark)),
      );
      expect(mark.photoPath, '$groupId/photo-1.jpg');
      final image = tester.widget<Image>(
        find.descendant(of: card, matching: find.byType(Image)),
      );
      expect(
        (image.image as NetworkImage).url,
        'https://photos.test/$groupId/photo-1.jpg',
      );
    });

    testWidgets('Home\'s new-group card shows it too, where its letter tile '
        'was', (tester) async {
      final auth = FakeAuth.signedInAs(jordan);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => auth.current?.id,
      );
      final groupId = crew.groupOf(jordan.id)!;
      crew.setPhotoElsewhere(groupId, '$groupId/photo-1.jpg');
      // No event yet: Home is the new group's, with the group card.
      await pumpApp(tester, auth: auth, crew: crew);

      final card = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(GroupCard),
      );
      expect(card, findsOneWidget);
      final mark = tester.widget<GroupMark>(
        find.descendant(of: card, matching: find.byType(GroupMark)),
      );
      expect(mark.photoPath, '$groupId/photo-1.jpg');
      expect(
        find.descendant(of: card, matching: find.byType(Image)),
        findsOneWidget,
      );
    });
  });

  testWidgets('a friend with no birthday yet (Sprint 18, Done when 9) is '
      'in no birthday tile and has no birthday line; their profile opens '
      'with no birthday card', (tester) async {
    final world = samWith({
      'robin': (firstName: 'Robin', birthMonth: 0, birthDay: 0),
      'cam': (firstName: 'Cam', birthMonth: 11, birthDay: 29),
    });
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await openCrew(tester);

    expect(tester.takeException(), isNull);
    expect([
      for (final card in cards(tester)) card.birthday.member.firstName,
    ], isNot(contains('Robin')));
    final robin = rowFor('Robin');
    await tester.ensureVisible(robin);
    await tester.pumpAndSettle();
    expect(tester.widget<AppListRow>(robin).subtitle, isNull);
    expect(tester.widget<AppListRow>(rowFor('Cam')).subtitle, isNotNull);

    await tester.tap(robin);
    await tester.pumpAndSettle();
    expect(find.byType(MemberScreen), findsOneWidget);
    expect(find.byType(MemberBirthdayCard), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
