// The avatar in a tab's top bar, for a real account (Sprint 4, decision
// 18): it shows for anyone signed in, with their own initial and
// join-order colour, and opens Your profile (Sprint 11, decision 7).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/you/you_profile.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_you_repository.dart';

/// Someone who signed up by email: not one of the test people.
const caleb = TestPerson(
  id: '7b0c9a52-0f1e-4c38-9d6b-3f2a51e0c001',
  firstName: 'Caleb',
  email: 'caleb@example.com',
);

void main() {
  testWidgets('a real account in a group gets its avatar, with its initial '
      'and colour, and it opens Your profile', (tester) async {
    final sam = testPeople.first;
    final auth = FakeAuth.signedInAs(caleb);
    final profiles = FakeProfileRepository(withProfile: [sam.id, caleb.id]);
    final crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      profiles: profiles,
      people: {
        ...fakePeople,
        caleb.id: (firstName: caleb.firstName, birthMonth: 3, birthDay: 9),
      },
    )..addGroup(name: 'The Usuals', members: [sam.id, caleb.id]);
    final you = FakeYouRepository(caller: () => auth.current?.id)
      ..put(
        caleb.id,
        YouProfile(firstName: caleb.firstName, birthMonth: 3, birthDay: 9),
      );
    await pumpApp(tester, auth: auth, profiles: profiles, crew: crew, you: you);
    expect(find.byType(HomeScreen), findsOneWidget);

    final avatar = find.descendant(
      of: find.byType(AccountButton),
      matching: find.byType(AppAvatar),
    );
    expect(avatar, findsOneWidget);
    final drawn = tester.widget<AppAvatar>(avatar);
    expect(drawn.name, caleb.firstName);
    expect(drawn.color, AvatarColor.forPerson(caleb.id));

    await tester.tap(find.byType(AccountButton));
    await tester.pumpAndSettle();
    expect(find.byType(YouScreen), findsOneWidget);
    expect(find.text(caleb.firstName), findsOneWidget);
    expect(auth.signOuts, 0);
  });
}
