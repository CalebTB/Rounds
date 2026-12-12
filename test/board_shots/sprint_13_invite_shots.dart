// Sprint 13 · Getting in, finished: an invite link and the way in from
// it, through the whole app on fakes. Taylor opens Jordan's link to The
// Usuals, as the boards draw it. MvpWebInvite is the website's page, not
// the app's, so it has no shot.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/invite_sheet_terms.dart';

import '../features/invite/invite_link_kit.dart';
import '../features/sign_in/sign_in_test_world.dart';
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_incoming_links.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_time_zone.dart';
import 'board_shot.dart';

final _link = Uri.parse('rounds://join/$code');
final _terms = Uri.parse('https://roundsapp.net/terms');

/// Puts the keyboard away and lets the screen settle.
Future<void> _still(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// A signed-out phone that opened Jordan's link to The Usuals, as a
/// release build shows it.
Future<SignInWorld> _openedLink(
  WidgetTester tester, {
  InvitePreview? preview,
}) async {
  final world = SignInWorld(brandNew: true, firstLink: _link);
  await pumpApp(
    tester,
    auth: world.auth,
    emailSignIn: world.emailSignIn,
    captchaTokens: world.captcha,
    appleSignIn: world.apple,
    profiles: world.profiles,
    crew: world.crew,
    clock: world.clock,
    incomingLinks: world.links,
    invitePreviews: FakeInviteRepository(() => preview ?? usualsInvite()),
    timeZone: FakeTimeZone.central,
    signInAsOffered: false,
    overrides: [inviteTermsPageProvider.overrideWithValue(_terms)],
  );
  return world;
}

/// From the invite, Join The Usuals and its Make your account sheet.
Future<SignInWorld> _sheet(WidgetTester tester) async {
  final world = await _openedLink(tester);
  await tester.tap(find.text('Join The Usuals'));
  await tester.pumpAndSettle();
  return world;
}

/// On to What's your email?, over the invite.
Future<SignInWorld> _email(WidgetTester tester) async {
  final world = await _sheet(tester);
  await tester.tap(find.text(strings.welcomeContinueWithEmail));
  await tester.pumpAndSettle();
  return world;
}

final sprint13Shots = [
  BoardShot(
    board: 'MvpInvite',
    dark: 'DarkInvite',
    open: (tester) async => _openedLink(tester),
  ),
  BoardShot(
    board: 'MvpInviteSheet',
    dark: 'DarkInviteSheet',
    open: (tester) async => _sheet(tester),
  ),
  BoardShot(
    board: 'MvpInviteEmail',
    dark: 'DarkInviteEmail',
    open: (tester) async {
      await _email(tester);
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpInviteCode',
    dark: 'DarkInviteCode',
    open: (tester) async {
      final world = await _email(tester);
      await tester.enterText(emailField.first, samsEmail);
      await tester.pumpAndSettle();
      await tester.tap(button(strings.signInSendCode));
      await settleMove(tester);
      await tester.pumpAndSettle();
      await world.wait(tester, const Duration(seconds: 36));
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpInviteProfile',
    dark: 'DarkInviteProfile',
    open: (tester) async {
      final taylor = testPeople[6];
      final auth = FakeAuth.signedInAs(taylor);
      final profiles = FakeProfileRepository(withProfile: [testPeople[0].id]);
      final crew = FakeCrewRepository(
        caller: () => auth.current?.id,
        profiles: profiles,
      );
      crew.addInvite(
        crew.addGroup(name: 'The Usuals', members: [testPeople[0].id]),
        code,
        expiresAt: DateTime(2026, 12, 5, 11, 35),
      );
      await pumpApp(
        tester,
        auth: auth,
        profiles: profiles,
        crew: crew,
        pendingInviteAtStart: code,
      );
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpInviteExpired',
    dark: 'DarkInviteExpired',
    open: (tester) async => _openedLink(
      tester,
      preview: const InviteExpired(inviterName: 'Jordan'),
    ),
  ),
  BoardShot(
    board: 'MvpInviteMember',
    dark: 'DarkInviteMember',
    open: (tester) => _taylorOpens(tester, inTheUsuals: true),
  ),
  BoardShot(
    board: 'V2InviteJoin',
    dark: 'DarkV2InviteJoin',
    open: (tester) => _taylorOpens(tester, inTheUsuals: false),
  ),
];

/// Taylor, set up, opens Jordan's link to The Usuals: already in it with
/// [inTheUsuals], or else in Book Club of her own.
Future<void> _taylorOpens(
  WidgetTester tester, {
  required bool inTheUsuals,
}) async {
  final taylor = testPeople[6];
  final auth = FakeAuth.signedInAs(taylor);
  final profiles = FakeProfileRepository.everyone();
  final crew = FakeCrewRepository(
    caller: () => auth.current?.id,
    profiles: profiles,
  );
  final usuals = crew.addGroup(
    name: 'The Usuals',
    members: [testPeople[0].id, if (inTheUsuals) taylor.id],
  );
  if (!inTheUsuals) crew.addGroup(name: 'Book Club', members: [taylor.id]);
  final live = usualsInvite();
  await pumpApp(
    tester,
    auth: auth,
    profiles: profiles,
    crew: crew,
    incomingLinks: FakeIncomingLinks(first: _link),
    invitePreviews: FakeInviteRepository(
      () => InviteLive(
        groupId: usuals,
        groupName: live.groupName,
        inviterName: live.inviterName,
        memberCount: live.memberCount,
        faces: live.faces,
        nextEvent: live.nextEvent,
      ),
    ),
    timeZone: FakeTimeZone.central,
  );
}
