// Done when 9 (Sprint 18, Builds line 14): someone who made their account
// on the website, with a name and no birthday, signs in to the app for the
// first time, is asked for their birthday on Your profile, the step
// already built, and lands with their one-off in the selector. Nobody who
// signed up in the app is asked again.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../features/one_offs/one_off_world.dart';
import '../../features/profile/profile_screen_support.dart' as profile;
import '../../support/app_harness.dart';
import '../../support/fake_profile_repository.dart';

void main() {
  /// Everyone has a whole profile but Sam, whose was made on the website:
  /// the fake counts it as not made, as the server's has no birthday.
  FakeProfileRepository webMadeSam() => FakeProfileRepository(
    withProfile: [
      for (final person in testPeople)
        if (person.id != sam.id) person.id,
    ],
  );

  testWidgets('a web-made account is sent to Your profile, then lands inside '
      'the one-off they made', (tester) async {
    final world = OneOffWorld(inGroup: false);
    final profiles = webMadeSam();
    await world.pump(tester, profiles: profiles);

    expect(find.byType(YourProfileScreen), findsOneWidget);
    // No skip: Your profile has no way past it but Continue.
    expect(find.text(strings.payLinksSkip), findsNothing);

    await profile.type(tester, profile.nameField, 'Sam');
    await profile.pickMonth(tester, 'March');
    await profile.type(tester, profile.dayField, '9');
    await profile.pressContinue(tester);

    expect(
      profiles.latest(sam.id),
      ProfileDraft(firstName: 'Sam', birthMonth: 3, birthDay: 9),
    );
    expect(find.byType(YourProfileScreen), findsNothing);
    expect(locationOf(tester), AppRoutes.oneOffEvent);
    expect(pill, findsOneWidget);
  });

  testWidgets('someone with a whole profile is never asked again', (
    tester,
  ) async {
    final world = OneOffWorld();
    final profiles = FakeProfileRepository.everyone();
    await world.pump(tester, profiles: profiles);
    expect(find.byType(YourProfileScreen), findsNothing);
    expect(locationOf(tester), AppRoutes.home);
    expect(profiles.saved, isEmpty);
  });
}
