// Invite to group's QR (MvpCrewInvite, MvpCrewInviteNew; Sprint 13): the
// QR is drawn from the invite link, and Make a new link replaces the QR and
// the code together. There is no Link row and no Text it (Caleb, Dec 9):
// the code, the QR and Share are enough. Sizes are in crew_sizes_test.dart,
// the skeletons in crew_landing_test.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_share_sheet.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];

/// [finder] on Invite to group only.
Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

/// What the QR on screen is drawn from: it is keyed by its own data.
String qrData(WidgetTester tester) =>
    (tester.widget<QrImageView>(onInvite(find.byType(QrImageView))).key!
            as ValueKey<String>)
        .value;

void main() {
  final link = InviteLinks.build('K7Q2XM').toString();

  testWidgets('the QR is drawn from the invite link, with its line under it, '
      'and no Link row under the Code row', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    expect(qrData(tester), link);
    expect(InviteLinks.codeIn(Uri.parse(qrData(tester))), 'K7Q2XM');
    expect(onInvite(find.text(strings.crewInviteLinkQrHint)), findsOneWidget);
    expect(onInvite(find.textContaining('/join/')), findsNothing);
    // Under the QR, the Code row.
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

  testWidgets('no Text it: Share is the one button', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    expect(onInvite(find.text('Text it')), findsNothing);
    expect(onInvite(find.byType(AppButton)), findsOneWidget);
  });

  testWidgets('Make a new link replaces the QR and the code', (
    tester,
  ) async {
    final share = FakeShareSheet();
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), share: share);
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
    expect(qrData(tester), fresh);

    final shareButton = button(strings.inviteShare, on: InviteScreen);
    await tester.ensureVisible(shareButton);
    await tester.pumpAndSettle();
    await tester.tap(shareButton);
    await tester.pumpAndSettle();
    expect(share.shared.single, contains(fresh));
  });
}
