// The message menu and its two sheets hold on the smallest and the
// largest phone, 320 and 430 points wide, at 1x, 2x and 3.1x text
// (decision 28): every choice and button whole and tappable, no line cut
// short and no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart'
    show largestPhone, phoneTextScales, smallestPhone;
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'chat_menu_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
        final where =
            'on the ${phone.name} at ${scale}x text, on ${platform.name}';

        testWidgets('the menu on a friend\'s long message and on your own: '
            'nothing is clipped $where', (tester) async {
          final world = MenuWorld(friendsBody: longWords, ownBody: longWords);
          await world.pump(
            tester,
            platform: platform,
            phone: phone,
            textScale: scale,
          );

          for (final own in [false, true]) {
            final bubble = find.byKey(
              ValueKey(own ? world.own.id : world.friends.id),
            );
            await tester.ensureVisible(bubble);
            await tester.pumpAndSettle();
            await tester.tap(bubble);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            // At a large text size the phone's own menu shows one choice
            // at a time, and steps on to the next with its own control.
            for (final label in [
              strings.chatCopy,
              own ? strings.chatDelete : strings.chatReport,
            ]) {
              await showInMenu(tester, label);
              await expectReachable(tester, menuItem(label), whole: true);
              expectNoBrokenWords(tester, within: phoneMenu);
            }
            await tester.tap(bubble);
            await tester.pumpAndSettle();
            expect(phoneMenu, findsNothing);
          }
        });

        testWidgets('the Delete and Report sheets: nothing is clipped $where', (
          tester,
        ) async {
          final world = MenuWorld();
          await world.pump(
            tester,
            platform: platform,
            phone: phone,
            textScale: scale,
          );

          for (final (words, item, title, message, confirm) in [
            (
              ownWords,
              strings.chatDelete,
              strings.chatDeleteTitle,
              strings.chatDeleteMessage,
              strings.chatDeleteConfirm,
            ),
            (
              friendsWords,
              strings.chatReport,
              strings.chatReportTitle,
              strings.chatReportMessage(AppConfig.appName, 'Jordan'),
              strings.chatReportConfirm,
            ),
          ]) {
            await tester.ensureVisible(bubbleOf(words));
            await tester.pumpAndSettle();
            await openMenu(tester, words);
            await showInMenu(tester, item);
            await tester.tap(menuItem(item));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final sheet = find.byType(AppSheetPanel);
            for (final text in [title, message]) {
              await expectReachable(
                tester,
                find.descendant(of: sheet, matching: find.text(text)),
                tappable: false,
              );
            }
            for (final label in [confirm, strings.chatSheetCancel]) {
              await expectReachable(tester, sheetButton(label), whole: true);
            }
            await expectReachable(
              tester,
              find.bySemanticsLabel(strings.sheetClose),
              whole: true,
            );
            expectNoBrokenWords(tester, within: sheet);

            await tester.ensureVisible(sheetButton(strings.chatSheetCancel));
            await tester.pumpAndSettle();
            await tester.tap(sheetButton(strings.chatSheetCancel));
            await tester.pumpAndSettle();
          }
          expect(world.chat.deletes, isEmpty);
          expect(world.chat.reports, isEmpty);
        });
      }
    }
  }
}
