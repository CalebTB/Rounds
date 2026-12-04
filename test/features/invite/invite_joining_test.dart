// The joining place (Sprint 13), through the real router on fakes: with
// a profile, no group and a pending invite, the gate sends the person
// there, and the invite's outcome moves them on.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/invite/invite_joining_screen.dart';
import 'package:rounds/features/invite/invite_link_screen.dart';
import 'package:rounds/features/invite/pending_invite.dart';
import 'package:rounds/features/invite/prefs_pending_invite_store.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../profile/profile_screen_support.dart' as profile;
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';

final taylor = testPeople[6];
final sam = testPeople[0];

/// Taylor signed in with no group, a profile unless [withProfile] is
/// false, and Sam's invite K7Q2XM pending, open until [expiresAt].
({FakeAuth auth, FakeProfileRepository profiles, FakeCrewRepository crew})
world({
  bool withProfile = true,
  DateTime? expiresAt,
  bool joinedElsewhere = false,
}) {
  final auth = FakeAuth.signedInAs(taylor);
  final profiles = FakeProfileRepository(
    withProfile: [sam.id, if (withProfile) taylor.id],
  );
  final crew = joinedElsewhere
      ? JoinedElsewhere(caller: () => auth.current?.id, profiles: profiles)
      : FakeCrewRepository(caller: () => auth.current?.id, profiles: profiles);
  final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
  crew.addInvite(
    sams,
    'K7Q2XM',
    expiresAt: expiresAt ?? DateTime(2026, 12, 5, 11, 35),
  );
  return (auth: auth, profiles: profiles, crew: crew);
}

/// Taylor got into a group on another phone just as this one used the
/// invite: the server says she is already in one.
class JoinedElsewhere extends FakeCrewRepository {
  JoinedElsewhere({required super.caller, super.profiles});

  @override
  Future<String> joinGroup(String code) {
    addGroup(name: 'Elsewhere', members: [taylor.id]);
    return super.joinGroup(code);
  }
}

Future<void> pumpWorld(
  WidgetTester tester,
  ({FakeAuth auth, FakeProfileRepository profiles, FakeCrewRepository crew})
  w, {
  bool settle = true,
}) => pumpApp(
  tester,
  auth: w.auth,
  profiles: w.profiles,
  crew: w.crew,
  pendingInviteAtStart: 'K7Q2XM',
  settle: settle,
);

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).last)).state.uri.path;

String? pendingOf(WidgetTester tester) =>
    containerOf(tester).read(pendingInviteProvider);

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      PrefsPendingInviteStore.key: 'K7Q2XM',
    }),
  );

  testWidgets('the invite gets them in: Home, the invite forgotten', (
    tester,
  ) async {
    final w = world();
    await pumpWorld(tester, w);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(w.crew.joinedWith, ['K7Q2XM']);
    expect(w.crew.groupOf(taylor.id), w.crew.groupOf(sam.id));
    expect(pendingOf(tester), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefsPendingInviteStore.key), isNull);
  });

  testWidgets('an expired invite goes back to it, forgotten', (tester) async {
    final w = world(expiresAt: DateTime(2026));
    await pumpWorld(tester, w);

    expect(locationOf(tester), AppRoutes.inviteLink('K7Q2XM'));
    expect(find.byType(InviteLinkScreen), findsOneWidget);
    expect(find.byType(JoinOrStartScreen), findsNothing);
    expect(pendingOf(tester), isNull);
  });

  testWidgets('an invite that is not there goes back to it too', (
    tester,
  ) async {
    final w = world();
    w.crew.joinFailure = const CrewFailure(CrewProblem.codeNotFound);
    await pumpWorld(tester, w);

    expect(locationOf(tester), AppRoutes.inviteLink('K7Q2XM'));
    expect(pendingOf(tester), isNull);
  });

  testWidgets('too many wrong codes: Join or start a group', (tester) async {
    final w = world();
    w.crew.joinFailure = const CrewFailure(CrewProblem.tooManyCodeTries);
    await pumpWorld(tester, w);

    expect(locationOf(tester), AppRoutes.join);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
    expect(pendingOf(tester), isNull);
  });

  testWidgets('already in a group after all: Home, as if it worked', (
    tester,
  ) async {
    final w = world(joinedElsewhere: true);
    await pumpWorld(tester, w);

    expect(w.crew.joinedWith, ['K7Q2XM']);
    expect(w.crew.groupOf(taylor.id), isNot(w.crew.groupOf(sam.id)));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(pendingOf(tester), isNull);
  });

  testWidgets('out of reach: the error state, the invite kept; Try again '
      'gets them in', (tester) async {
    final w = world();
    w.crew.joinFailure = const CrewFailure(CrewProblem.unreachable);
    await pumpWorld(tester, w);

    expect(find.byType(InviteJoiningScreen), findsOneWidget);
    expect(find.text(strings.inviteJoiningFailedTitle), findsOneWidget);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(pendingOf(tester), 'K7Q2XM');

    w.crew.joinFailure = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(pendingOf(tester), isNull);
  });

  testWidgets('with no profile, Your profile shows no step dots, and '
      'Continue skips Pay links for the joining place, then Home', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final w = world(withProfile: false);
    await pumpWorld(tester, w);

    expect(find.byType(YourProfileScreen), findsOneWidget);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(1, 3)), findsNothing);
    expect(pendingOf(tester), 'K7Q2XM');

    await typeShown(tester, profile.nameField, 'Taylor');
    await profile.pickMonth(tester, 'March');
    await typeShown(tester, profile.dayField, '9');
    await tester.ensureVisible(profile.continueButton);
    await tester.pumpAndSettle();
    await tester.tap(profile.continueButton);
    await tester.pumpAndSettle();

    expect(find.byType(PayLinksScreen, skipOffstage: false), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(w.crew.joinedWith, ['K7Q2XM']);
    expect(pendingOf(tester), isNull);
    semantics.dispose();
  });
}

/// Types [text] into [field] once it is scrolled into view.
Future<void> typeShown(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}
