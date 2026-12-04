// What the Join or start a group screen tests share: Taylor, with a profile
// and no group, opening on Join; Sam's group with a live and an expired
// code; and ways to type and tap.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_profile_repository.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

/// The live code for Sam's group, and one that ran out yesterday.
const liveCode = 'K7Q2XM';
const expiredCode = 'W4H9JC';

/// Who is who, and the fakes behind the screen.
class JoinWorld {
  JoinWorld() {
    crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      profiles: profiles,
    );
    samsGroup = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    crew
      ..addInvite(
        samsGroup,
        liveCode,
        expiresAt: testToday.add(const Duration(days: 7)),
      )
      ..addInvite(
        samsGroup,
        expiredCode,
        expiresAt: testToday.subtract(const Duration(days: 1)),
      );
  }

  final auth = FakeAuth.signedInAs(taylor);
  final profiles = VanishingProfiles(withProfile: [sam.id, taylor.id]);
  late final FakeCrewRepository crew;
  late final String samsGroup;
}

/// Profiles in memory, one of which can be gone from the server after the
/// app has seen it, as if deleted on another phone.
class VanishingProfiles extends FakeProfileRepository {
  VanishingProfiles({super.withProfile});

  final _gone = <String>{};

  void forget(String personId) => _gone.add(personId);

  @override
  bool has(String personId) => !_gone.contains(personId) && super.has(personId);

  @override
  Future<bool> hasProfile(String personId) async =>
      await super.hasProfile(personId) && !_gone.contains(personId);
}

/// Opens the app as Taylor, who lands on Join or start a group: a cold
/// start with a profile and no group.
Future<JoinWorld> openJoin(
  WidgetTester tester, {
  FakeLimitsRepository? limits,
  Phone phone = everydayPhone,
  double textScale = 1,
  String? seenInvite,
}) async {
  final world = JoinWorld();
  await pumpApp(
    tester,
    auth: world.auth,
    profiles: world.profiles,
    crew: world.crew,
    limits: limits,
    phone: phone,
    textScale: textScale,
    seenInviteAtStart: seenInvite,
  );
  expect(find.byType(JoinOrStartScreen), findsOneWidget);
  return world;
}

/// [type] on Join or start a group, and not on a screen fading in over it.
Finder onJoin(Type type) => find.descendant(
  of: find.byType(JoinOrStartScreen),
  matching: find.byType(type),
);

/// The invite code field, in the "Join a group" card.
Finder get codeField => onJoin(AppTextField).first;

/// The group name field, in the "Start a new group" card.
Finder get groupNameField => onJoin(AppTextField).last;

/// The main button at the bottom.
Finder get mainButton => onJoin(AppButton);

/// Types [text] into [field], as the keyboard would, replacing what is
/// there.
Future<void> typeInto(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

/// What [field] holds now.
String textIn(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .controller
    .text;

AppButton buttonOf(WidgetTester tester) => tester.widget<AppButton>(mainButton);

/// [text] shown under [field].
Finder under(Finder field, String text) =>
    find.descendant(of: field, matching: find.text(text));

/// The keyboard key [field] asks for.
TextInputAction keyOf(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .textInputAction!;

/// Opens the keyboard on [field], as a tap would.
Future<void> focus(WidgetTester tester, Finder field) async {
  await tester.showKeyboard(
    find.descendant(of: field, matching: find.byType(EditableText)),
  );
  await tester.pump();
}
