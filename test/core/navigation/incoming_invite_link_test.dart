// Links that open the app (Sprint 13): an invite link, at a cold start or
// while the app runs, lands on its invite; any other link is left alone.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/links/incoming_links.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/invite/invite_link_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';

/// Links a test sends, as the phone would.
class FakeIncomingLinks implements IncomingLinks {
  FakeIncomingLinks({this.first});

  final Uri? first;
  final _later = StreamController<Uri>.broadcast();

  void open(Uri link) => _later.add(link);

  @override
  Future<Uri?> initial() async => first;

  @override
  Stream<Uri> get later => _later.stream;
}

String locationOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).last)).state.uri.path;

void main() {
  testWidgets('a link opened while the app runs lands on its invite, '
      'signed out', (tester) async {
    final links = FakeIncomingLinks();
    await pumpApp(tester, auth: FakeAuth.signedOut(), incomingLinks: links);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    links.open(Uri.parse('rounds://join/k7m2qx'));
    await tester.pumpAndSettle();

    expect(locationOf(tester), AppRoutes.inviteLink('K7M2QX'));
    final screen = tester.widget<InviteLinkScreen>(
      find.byType(InviteLinkScreen),
    );
    expect(screen.code, 'K7M2QX');
  });

  testWidgets('the link that started the app lands on its invite, signed in '
      'and in a group', (tester) async {
    final links = FakeIncomingLinks(first: InviteLinks.build('K7M2QX'));
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(testPeople[0]),
      incomingLinks: links,
    );

    expect(locationOf(tester), AppRoutes.inviteLink('K7M2QX'));
    expect(find.byType(InviteLinkScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('a link that is not an invite is left alone', (tester) async {
    final links = FakeIncomingLinks();
    await pumpApp(tester, auth: FakeAuth.signedOut(), incomingLinks: links);

    links.open(Uri.parse('rounds://auth?code=abc'));
    links.open(Uri.parse('rounds://join/not-a-code'));
    await tester.pumpAndSettle();

    expect(locationOf(tester), AppRoutes.welcome);
  });

  testWidgets('signed out, the email over an invite stays, for that invite', (
    tester,
  ) async {
    final links = FakeIncomingLinks();
    await pumpApp(tester, auth: FakeAuth.signedOut(), incomingLinks: links);
    links.open(InviteLinks.build('K7M2QX'));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Navigator).last));
    unawaited(router.push(AppRoutes.inviteLinkEmail('K7M2QX')));
    await tester.pumpAndSettle();

    expect(locationOf(tester), AppRoutes.inviteLinkEmail('K7M2QX'));
    final email = tester.widget<EmailScreen>(find.byType(EmailScreen));
    expect(email.inviteCode, 'K7M2QX');
  });
}
