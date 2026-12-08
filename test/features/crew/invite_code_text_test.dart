// Invite codes from Sprint 16: eight characters, shown as two groups of
// four and copied plain; a six-character code from before shows as it is
// and still opens as a link.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/links/invite_links.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/invite_code_row.dart';
import 'package:rounds/features/crew/invite_code_text.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/app_harness.dart';
import 'crew_test_kit.dart' show PhoneClipboard;

Future<void> pumpRow(WidgetTester tester, String code) async {
  usePhone(tester, everydayPhone);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: InviteCodeRow(code: code)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('InviteCodeText.shown', () {
    test('eight characters: two groups of four', () {
      expect(InviteCodeText.shown('K7Q2XMAB'), 'K7Q2 XMAB');
    });

    test('six characters: as it is', () {
      expect(InviteCodeText.shown('K7Q2XM'), 'K7Q2XM');
    });
  });

  group('InviteLinks.codeIn', () {
    test('reads an eight-character code and a six-character one', () {
      expect(InviteLinks.codeIn(InviteLinks.build('K7Q2XMAB')), 'K7Q2XMAB');
      expect(InviteLinks.codeIn(InviteLinks.build('k7q2xm')), 'K7Q2XM');
    });

    test('reads no seven-character code', () {
      expect(InviteLinks.codeIn(InviteLinks.build('K7Q2XMA')), isNull);
    });
  });

  testWidgets('the Code row shows an eight-character code in two groups and '
      'copies it plain', (tester) async {
    final clipboard = PhoneClipboard(tester);
    await pumpRow(tester, 'K7Q2XMAB');
    expect(find.text('K7Q2 XMAB'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(InviteCodeRow),
        matching: find.byType(CopyButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(clipboard.copied, ['K7Q2XMAB']);
  });

  testWidgets('the Code row shows a six-character code as it is', (
    tester,
  ) async {
    await pumpRow(tester, 'K7Q2XM');
    expect(find.text('K7Q2XM'), findsOneWidget);
  });
}
