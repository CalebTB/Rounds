// A crewmate's profile photo shows on their Crew row (Sprint 11, decision
// 6); someone with no photo keeps their initial.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_profile_photos.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

void main() {
  testWidgets('a crewmate\'s row shows their photo, yours your initial', (
    tester,
  ) async {
    final path = '${sam.id}/one.jpg';
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(jordan),
      profilePhotos: {sam.id: path},
    );
    await openCrew(tester);

    final photo = TestPhoto(Uri.parse('https://photos.test/$path'));
    await tester.runAsync(
      () => precacheImage(photo, tester.element(rowFor('Sam'))),
    );
    await tester.pump();

    final samsFace = find.descendant(
      of: rowFor('Sam'),
      matching: find.byType(AppAvatar),
    );
    expect(
      find.descendant(
        of: samsFace,
        matching: find.byWidgetPredicate(
          (widget) => widget is Image && widget.image == photo,
        ),
      ),
      findsOneWidget,
    );
    final yourFace = find.descendant(
      of: rowFor(strings.crewYou),
      matching: find.byType(AppAvatar),
    );
    expect(
      find.descendant(of: yourFace, matching: find.byType(Image)),
      findsNothing,
    );
    expect(
      find.descendant(of: yourFace, matching: find.text('J')),
      findsOneWidget,
    );
  });
}
