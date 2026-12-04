// Invite to group's link and QR (MvpCrewInvite, MvpCrewInviteNew; Sprint
// 13): the QR and the Link row are drawn from the invite link, the link's
// Copy copies it, Text it opens Messages with it typed, and Make a new link
// replaces the QR, the code and the link together. Sizes are in
// crew_sizes_test.dart, the skeletons in crew_landing_test.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/invite_link_row.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/crew/invite_text_message.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_link_opener.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];

/// [finder] on Invite to group only.
Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

Finder textItButton() => button(strings.crewInviteLinkTextIt, on: InviteScreen);

/// What the QR on screen is drawn from: it is keyed by its own data.
String qrData(WidgetTester tester) =>
    (tester.widget<QrImageView>(onInvite(find.byType(QrImageView))).key!
            as ValueKey<String>)
        .value;

Future<void> tapTextIt(WidgetTester tester) async {
  await tester.ensureVisible(textItButton());
  await tester.pumpAndSettle();
  await tester.tap(textItButton());
  await tester.pumpAndSettle();
}

void main() {
  final link = InviteLinks.build('K7Q2XM').toString();

  testWidgets('the QR is drawn from the invite link, with its line under it, '
      'and the Link row shows the link\'s end', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    expect(qrData(tester), link);
    expect(InviteLinks.codeIn(Uri.parse(qrData(tester))), 'K7Q2XM');
    expect(onInvite(find.text(strings.crewInviteLinkQrHint)), findsOneWidget);
    expect(onInvite(find.text(strings.crewInviteLinkLabel)), findsOneWidget);
    expect(onInvite(find.text('…/join/K7Q2XM')), findsOneWidget);
    // Under the QR, the Code row, then the Link row, in one group.
    expect(
      tester.getTopLeft(onInvite(find.text(strings.crewInviteLinkLabel))).dy,
      greaterThan(
        tester.getTopLeft(onInvite(find.text(strings.inviteCodeLabel))).dy,
      ),
    );
    expect(
      tester.getTopLeft(onInvite(find.text(strings.inviteCodeLabel))).dy,
      greaterThan(tester.getBottomLeft(onInvite(find.byType(QrImageView))).dy),
    );
  });

  testWidgets('the QR is plum on the surface, so a camera reads it', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    final qr = tester.widget<QrImageView>(onInvite(find.byType(QrImageView)));
    final c = tester.element(onInvite(find.byType(QrImageView))).colors;
    expect(qr.dataModuleStyle.color, c.plum);
    expect(qr.eyeStyle.color, c.plum);
    expect(qr.backgroundColor, c.surface);
    final side = tester.getSize(onInvite(find.byType(QrImageView)));
    expect(side.width, side.height);
  });

  testWidgets('the Link row\'s Copy puts the whole link on the clipboard', (
    tester,
  ) async {
    final clipboard = PhoneClipboard(tester);
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    final copy = find.descendant(
      of: find.byType(InviteLinkRow),
      matching: find.byType(CopyButton),
    );
    await tester.ensureVisible(copy);
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pump();
    expect(clipboard.copied, [link]);
    await tester.pumpAndSettle();
  });

  testWidgets('Text it is plum and opens Messages with the link typed', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), links: links);
    await openInvite(tester);

    final textIt = tester.widget<AppButton>(textItButton());
    expect(textIt.tone, AppButtonTone.primary);
    expect(textIt.icon, AppIcons.message);
    await tapTextIt(tester);

    final sms = links.opened.single;
    expect(sms.scheme, 'sms');
    final body = Uri.decodeComponent(sms.toString().split('body=').last);
    expect(body, 'Join The Usuals on ${AppConfig.appName}: $link');
  });

  testWidgets('when Messages won\'t open, a toast says so and its Retry '
      'opens it again', (tester) async {
    final links = FakeLinkOpener()..opens = false;
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), links: links);
    await openInvite(tester);

    await tapTextIt(tester);
    expect(
      find.text(strings.crewInviteLinkTextFailed).hitTestable(),
      findsOneWidget,
    );
    links.opens = true;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(links.opened, hasLength(2));
  });

  testWidgets('Make a new link replaces the QR, the code and the link', (
    tester,
  ) async {
    final clipboard = PhoneClipboard(tester);
    final links = FakeLinkOpener();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), links: links);
    await openInvite(tester);
    final newLink = onInvite(find.byType(InviteNewCodeButton));
    await tester.ensureVisible(newLink);
    await tester.pumpAndSettle();
    await tester.tap(newLink);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(AppButton, strings.inviteNewCodeConfirm).first,
    );
    await tester.pumpAndSettle();

    final fresh = InviteLinks.build('P3R8TN').toString();
    expect(onInvite(find.text('K7Q2XM')), findsNothing);
    expect(onInvite(find.text('P3R8TN')), findsOneWidget);
    expect(onInvite(find.text('…/join/K7Q2XM')), findsNothing);
    expect(onInvite(find.text('…/join/P3R8TN')), findsOneWidget);
    expect(qrData(tester), fresh);

    final copy = find.descendant(
      of: find.byType(InviteLinkRow),
      matching: find.byType(CopyButton),
    );
    await tester.ensureVisible(copy);
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pump();
    expect(clipboard.copied, [fresh]);
    await tester.pumpAndSettle();

    await tapTextIt(tester);
    expect(
      links.opened.single.toString(),
      contains(Uri.encodeComponent(fresh)),
    );
  });

  group('the sms link', () {
    const body = 'Join The Usuals: rounds://join/K7Q2XM & more';

    test('iPhone reads the body after "sms:&body="', () {
      final sms = inviteTextMessage(body, platform: TargetPlatform.iOS);
      expect(sms.toString(), 'sms:&body=${Uri.encodeComponent(body)}');
    });

    test('Android reads it after "sms:?body="', () {
      final sms = inviteTextMessage(body, platform: TargetPlatform.android);
      expect(sms.toString(), 'sms:?body=${Uri.encodeComponent(body)}');
    });

    test('a space is %20, never +, and & stays inside the body', () {
      final sms = inviteTextMessage(body, platform: TargetPlatform.android);
      expect(sms.toString(), isNot(contains('+')));
      expect(sms.toString(), contains('%20'));
      expect(sms.toString(), contains('%26'));
    });
  });
}
