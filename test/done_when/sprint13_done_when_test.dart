// Sprint 13, Getting in: its "Done when" list, line by line, through the
// whole app on fakes. What only a real phone can prove (a link tapped in
// Messages, the web page, Apple's own sheet, a camera reading the QR) is
// in docs/sprints/sprint-13-phone-steps.md.
//
//   1. a link opens Join for that group      -> group 1 below (phone: step 1)
//   2. an expired or replaced link says so   -> group 2
//   3. someone already in goes straight in   -> group 3
//   4. the email link signs in, the code too -> group 4 (more: email_link_test)
//   5. Apple makes an account, then returns  -> group 5 (real Apple ID: phone)
//   6. the QR opens the same place as a link -> group 6 (a camera: phone)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/invite_link_row.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/invite/invite_joining_screen.dart';
import 'package:rounds/features/invite/invite_link_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../support/fake_incoming_links.dart';
import '../features/crew/crew_test_kit.dart' show PhoneClipboard, openInvite;
import '../features/invite/invite_joining_test.dart' show typeShown;
import '../features/profile/profile_screen_support.dart' as profile;
import '../features/sign_in/sign_in_test_world.dart' show emailField, typeCode;
import '../support/app_harness.dart';
import '../support/fake_apple_sign_in.dart';
import '../support/fake_auth.dart';
import '../support/fake_crew_invite_previews.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_email_code_sign_in.dart';
import '../support/fake_link_opener.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_share_sheet.dart';

const code = 'K7Q2XM';
const typedEmail = 'taylor@example.com';

final sam = testPeople[0];
final taylor = testPeople[6];

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).last)).state.uri.path;

/// Sam's group "The Usuals", with a live invite [code], and Taylor, who has
/// an account or not and is in no group, on a phone that is signed in or
/// not. The invite looks-up read the same crew the app does.
class World {
  World({bool signedIn = false, bool taylorHasProfile = true})
    : auth = signedIn ? FakeAuth.signedInAs(taylor) : FakeAuth.signedOut() {
    profiles = FakeProfileRepository(
      withProfile: [sam.id, if (taylorHasProfile) taylor.id],
    );
    crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      profiles: profiles,
    );
    usuals = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    crew.addInvite(usuals, code, expiresAt: DateTime(2026, 12, 5, 11, 35));
    previews = FakeCrewInvitePreviews(
      crew,
      groupName: 'The Usuals',
      inviterName: 'Sam',
    );
    emailSignIn = FakeEmailCodeSignIn(onSignedIn: () => auth.emit(taylor));
    apple = FakeAppleSignIn(onSignedIn: () => auth.emit(taylor));
  }

  final FakeAuth auth;
  late final FakeProfileRepository profiles;
  late final FakeCrewRepository crew;
  late final String usuals;
  late final FakeCrewInvitePreviews previews;
  late final FakeEmailCodeSignIn emailSignIn;
  late final FakeAppleSignIn apple;
  final links = FakeIncomingLinks();

  Future<void> pump(WidgetTester tester, {Uri? first}) => pumpApp(
    tester,
    auth: auth,
    profiles: profiles,
    crew: crew,
    emailSignIn: emailSignIn,
    appleSignIn: apple,
    invitePreviews: previews,
    incomingLinks: first == null ? links : FakeIncomingLinks(first: first),
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('1. A link opens Join for that group', () {
    testWidgets('signed out: Join, Make your account, email, code, Your '
        'profile with no step dots, the joining place, Home, never Pay '
        'links', (tester) async {
      final semantics = tester.ensureSemantics();
      final world = World(taylorHasProfile: false);
      await world.pump(tester);
      expect(find.byType(WelcomeScreen), findsOneWidget);

      world.links.open(InviteLinks.build(code));
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.inviteLink(code));
      expect(find.text('Sam invited you to'), findsOneWidget);
      expect(find.text('The Usuals'), findsOneWidget);

      await tapText(tester, 'Join The Usuals');
      expect(find.text(strings.invitePreviewSheetTitle), findsOneWidget);
      await tapText(tester, strings.invitePreviewSheetEmail);
      expect(locationOf(tester), AppRoutes.inviteLinkEmail(code));

      await tester.enterText(emailField.first, typedEmail);
      await tester.pumpAndSettle();
      await tapText(tester, strings.signInSendCode);
      expect(find.byType(CodeScreen), findsOneWidget);
      expect(world.emailSignIn.sent, [typedEmail]);

      await typeCode(tester, world.emailSignIn.rightCode);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.byType(YourProfileScreen), findsOneWidget);
      expect(find.bySemanticsLabel(strings.stepDotsLabel(1, 3)), findsNothing);
      await typeShown(tester, profile.nameField, 'Taylor');
      await profile.pickMonth(tester, 'March');
      await typeShown(tester, profile.dayField, '9');
      await tester.ensureVisible(profile.continueButton);
      await tester.pumpAndSettle();
      await tester.tap(profile.continueButton);
      await tester.pumpAndSettle();

      expect(find.byType(PayLinksScreen, skipOffstage: false), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.joinedWith, [code]);
      expect(world.crew.groupOf(taylor.id), world.usuals);
      semantics.dispose();
    });

    testWidgets('signed in with a profile and no group: Join goes straight '
        'in, no account sheet', (tester) async {
      final world = World(signedIn: true);
      await world.pump(tester, first: InviteLinks.build(code));
      expect(find.byType(InviteLinkScreen), findsOneWidget);

      await tapText(tester, 'Join The Usuals');
      expect(find.text(strings.invitePreviewSheetTitle), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(InviteJoiningScreen), findsNothing);
      expect(world.crew.joinedWith, [code]);
      expect(world.crew.groupOf(taylor.id), world.usuals);
    });

    testWidgets('the web form of the link, in any case, opens the same '
        'place', (tester) async {
      final world = World(signedIn: true);
      await world.pump(tester);
      world.links.open(Uri.parse('rounds://join/${code.toLowerCase()}'));
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.inviteLink(code));
      expect(find.text('Join The Usuals'), findsOneWidget);
    });
  });

  group('2. An expired or replaced link says so', () {
    final expired = find.text(strings.invitePreviewExpiredTitle);

    for (final (name, change) in <(String, void Function(World))>[
      ('expired', (w) => w.crew.invites[code]!.expiresAt = DateTime(2026)),
      ('revoked', (w) => w.crew.invites[code]!.revoked = true),
    ]) {
      testWidgets('a $name code says so and offers no Join', (tester) async {
        final world = World();
        change(world);
        await world.pump(tester, first: InviteLinks.build(code));

        expect(expired, findsOneWidget);
        expect(find.text('Join The Usuals'), findsNothing);
        expect(find.text(strings.invitePreviewEnterCode), findsOneWidget);
      });
    }

    testWidgets('a code nobody made reads the same', (tester) async {
      final world = World();
      await world.pump(tester, first: InviteLinks.build('P3R8TN'));
      expect(expired, findsOneWidget);
      expect(find.text('Join The Usuals'), findsNothing);
    });

    testWidgets('after Make a new link, the old link says expired and the '
        'new one is live', (tester) async {
      final world = World();
      world.crew.addMember(world.usuals, taylor.id);
      world.auth.emit(taylor);
      await world.pump(tester);
      await openInvite(tester);
      final makeNew = find.descendant(
        of: find.byType(InviteScreen),
        matching: find.byType(InviteNewCodeButton),
      );
      await tester.ensureVisible(makeNew);
      await tester.pumpAndSettle();
      await tester.tap(makeNew);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(AppButton, strings.inviteNewCodeConfirm).first,
      );
      await tester.pumpAndSettle();
      final fresh = world.crew.invites.keys.singleWhere((c) => c != code);

      world.links.open(InviteLinks.build(code));
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.inviteLink(code));
      expect(expired, findsOneWidget);

      world.links.open(InviteLinks.build(fresh));
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.inviteLink(fresh));
      expect(expired, findsNothing);
      expect(
        find.text(strings.invitePreviewMemberTitle('The Usuals')),
        findsOneWidget,
      );
    });
  });

  group('3. Someone already in the group goes straight in', () {
    testWidgets('their own group\'s link says already in; Open lands on '
        'Home; nothing joins', (tester) async {
      final world = World(signedIn: true);
      world.crew.addMember(world.usuals, taylor.id);
      await world.pump(tester, first: InviteLinks.build(code));

      expect(
        find.text(strings.invitePreviewMemberTitle('The Usuals')),
        findsOneWidget,
      );
      expect(find.text('Join The Usuals'), findsNothing);
      await tapText(tester, strings.invitePreviewOpenGroup('The Usuals'));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.joinedWith, isEmpty);
      expect(world.crew.groupOf(taylor.id), world.usuals);
    });

    // Since Sprint 16 (V2InviteJoin) another group's link adds it and keeps
    // theirs, where Sprint 13 said one group at a time.
    testWidgets('another group\'s link: Join adds it, keeping theirs, and '
        'lands in it', (tester) async {
      final world = World(signedIn: true);
      final other = world.crew.addGroup(
        name: 'Book Club',
        members: [taylor.id],
      );
      await world.pump(tester, first: InviteLinks.build(code));

      expect(find.text(strings.inviteJoinTitle('The Usuals')), findsOneWidget);
      await tapText(tester, 'Join The Usuals');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.joinedWith, [code]);
      expect(world.crew.groupsOf(taylor.id), [other, world.usuals]);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(container.read(currentGroupIdProvider), world.usuals);
    });

    testWidgets('another group\'s link: Not now joins nothing', (tester) async {
      final world = World(signedIn: true);
      final other = world.crew.addGroup(
        name: 'Book Club',
        members: [taylor.id],
      );
      await world.pump(tester, first: InviteLinks.build(code));

      await tapText(tester, strings.inviteJoinNotNow);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.joinedWith, isEmpty);
      expect(world.crew.groupsOf(taylor.id), [other]);
    });
  });

  group('4. The email link signs in on the same phone, and the code '
      'still works', () {
    Future<World> atCode(WidgetTester tester) async {
      final world = World();
      await world.pump(tester);
      await tapText(tester, strings.welcomeContinueWithEmail);
      await tester.enterText(emailField.first, typedEmail);
      await tester.pumpAndSettle();
      await tapText(tester, strings.signInSendCode);
      expect(find.byType(CodeScreen), findsOneWidget);
      return world;
    }

    testWidgets('a session from the link moves Check your email on with '
        'no code typed', (tester) async {
      final world = await atCode(tester);
      world.auth.emit(taylor);
      await tester.pumpAndSettle();
      expect(world.emailSignIn.checked, isEmpty);
      expect(find.byType(CodeScreen), findsNothing);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.byType(JoinOrStartScreen), findsOneWidget);
    });

    testWidgets('the typed code still signs in', (tester) async {
      final world = await atCode(tester);
      await typeCode(tester, world.emailSignIn.rightCode);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(world.emailSignIn.checked, [
        (typedEmail, world.emailSignIn.rightCode),
      ]);
      expect(find.byType(CodeScreen), findsNothing);
    });
  });

  group('5. Sign in with Apple makes an account, and again returns to the '
      'same one', () {
    final apple = find.byType(SignInWithAppleButton);
    final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

    testWidgets('the first sign-in lands on Your profile; signing out and '
        'in again is the same person', (tester) async {
      final world = World(taylorHasProfile: false);
      await world.pump(tester);

      await tester.ensureVisible(apple);
      await tester.pumpAndSettle();
      await tester.tap(apple);
      await tester.pumpAndSettle();
      expect(find.byType(YourProfileScreen), findsOneWidget);
      final first = world.auth.current!.id;

      world.auth.emit(null);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);

      await tester.ensureVisible(apple);
      await tester.pumpAndSettle();
      await tester.tap(apple);
      await tester.pumpAndSettle();
      expect(world.apple.tries, 2);
      expect(world.auth.current!.id, first);
      // No profile was saved, so the same account is still at the start.
      expect(find.byType(YourProfileScreen), findsOneWidget);
    }, variant: iPhone);
  });

  group('6. The QR opens the same place as the link', () {
    testWidgets('the QR, the copied link, Share and Text it all carry '
        'InviteLinks.build(code), and the incoming link handler routes it '
        'to that code', (tester) async {
      final clipboard = PhoneClipboard(tester);
      final share = FakeShareSheet();
      final opener = FakeLinkOpener();
      final world = World(signedIn: true);
      world.crew.addMember(world.usuals, taylor.id);
      await pumpApp(
        tester,
        auth: world.auth,
        profiles: world.profiles,
        crew: world.crew,
        invitePreviews: world.previews,
        incomingLinks: world.links,
        share: share,
        links: opener,
      );
      await openInvite(tester);
      final link = InviteLinks.build(code).toString();
      Finder onInvite(Finder f) =>
          find.descendant(of: find.byType(InviteScreen), matching: f);

      final qr = tester.widget<QrImageView>(onInvite(find.byType(QrImageView)));
      final qrLink = (qr.key! as ValueKey<String>).value;
      expect(qrLink, link);

      final copy = find.descendant(
        of: find.byType(InviteLinkRow),
        matching: find.byType(CopyButton),
      );
      await tester.ensureVisible(copy);
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(clipboard.copied, [link]);

      Future<void> tapButton(String label) async {
        final b = onInvite(find.widgetWithText(AppButton, label)).first;
        await tester.ensureVisible(b);
        await tester.pumpAndSettle();
        await tester.tap(b);
        await tester.pumpAndSettle();
      }

      await tapButton(strings.inviteShare);
      expect(share.shared.single, contains(link));
      await tapButton(strings.crewInviteLinkTextIt);
      final sms = Uri.decodeComponent(
        opener.opened.single.toString().split('body=').last,
      );
      expect(sms, contains(link));

      // Whatever a camera reads off the QR is what the app routes on.
      for (final read in [qrLink, clipboard.copied.single]) {
        expect(InviteLinks.codeIn(Uri.parse(read)), code);
        world.links.open(Uri.parse(read));
        await tester.pumpAndSettle();
        expect(locationOf(tester), AppRoutes.inviteLink(code));
        expect(
          find.text(strings.invitePreviewMemberTitle('The Usuals')),
          findsOneWidget,
        );
        GoRouter.of(
          tester.element(find.byType(Navigator).last),
        ).go(AppRoutes.crewInvite);
        await tester.pumpAndSettle();
      }
    });

    test('the link reads back to its code in either form, and nothing '
        'else is an invite', () {
      expect(InviteLinks.codeIn(InviteLinks.build(code)), code);
      expect(InviteLinks.codeIn(Uri.parse('rounds://join/oops')), isNull);
      expect(InviteLinks.codeIn(Uri.parse('rounds://auth?code=$code')), isNull);
    });
  });
}
