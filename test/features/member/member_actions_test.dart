// A member's More menu (MvpMemberMenu), Block (MvpMemberBlock), Blocked
// with Unblock (MvpMemberBlocked), and Report in the Block sheet's shape
// (Caleb, Dec 1): each asks first; a block shows the banner and nobody
// else can tell; a report says thanks; each failure says so with Retry.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/member/blocks_repository.dart';
import 'package:rounds/features/member/member_blocked_banner.dart';
import 'package:rounds/features/member/member_icons.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_member_actions.dart';
import '../../support/fake_time_zone.dart';
import 'member_test_kit.dart';

/// The app on [auth]'s phone with these blocks and reports.
Future<void> pumpWith(
  WidgetTester tester, {
  required FakeAuth auth,
  FakeBlocksRepository? blocks,
  FakeReportsRepository? reports,
}) => pumpApp(
  tester,
  auth: auth,
  blocks: blocks,
  reports: reports,
  timeZone: FakeTimeZone.central,
);

Finder get banner => onMember(find.byType(MemberBlockedBanner));

Finder get unblockButton => buttonIn(banner, strings.memberUnblock);

/// The labels of the sheet's buttons, top to bottom.
List<AppButton> sheetButtons(WidgetTester tester) => tester
    .widgetList<AppButton>(
      find.descendant(of: sheet, matching: find.byType(AppButton)),
    )
    .toList();

/// The labels of the More menu's rows, top to bottom.
List<AppSheetAction> menuRows(WidgetTester tester) =>
    tester.widget<AppSheetActions>(find.byType(AppSheetActions)).actions;

void main() {
  group('MvpMemberMenu', () {
    testWidgets('the sheet is titled with their name: Block, then Report, '
        'each with its line', (tester) async {
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);
      await openMenu(tester);

      expect(inSheet('Jordan'), findsOneWidget);
      final rows = menuRows(tester);
      expect(
        [for (final row in rows) (row.label, row.detail, row.icon)],
        [
          (
            'Block Jordan',
            'Hide Jordan’s chat messages from you.',
            MemberIcons.block,
          ),
          (
            'Report Jordan',
            'Tell the ${AppConfig.appName} team about a problem.',
            MemberIcons.report,
          ),
        ],
      );
      expect(rows.any((row) => row.destructive), isFalse);

      // The close button takes it away, with nothing done.
      await tester.tap(
        find.descendant(of: sheet, matching: find.byType(AppIconButton)),
      );
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    });

    testWidgets('once they are blocked, the menu has Report only', (
      tester,
    ) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      await openMenu(tester);

      expect(
        [for (final row in menuRows(tester)) row.label],
        ['Report Jordan'],
      );
    });
  });

  group('MvpMemberBlock and MvpMemberBlocked', () {
    testWidgets('Block asks first: "Block Jordan?", what it means, a primary '
        'Block Jordan over a ghost Cancel', (tester) async {
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');

      expect(inSheet('Block Jordan?'), findsOneWidget);
      expect(
        inSheet(
          'You won’t see Jordan’s chat messages, and Jordan isn’t told. You '
          'both stay in The Usuals and still see the same events. You can '
          'unblock from Jordan’s profile any time.',
        ),
        findsOneWidget,
      );
      final buttons = sheetButtons(tester);
      expect([for (final b in buttons) b.label], ['Block Jordan', 'Cancel']);
      expect(buttons.first.tone, AppButtonTone.primary);
      expect(buttons.first.size, AppButtonSize.large);
      expect(buttons.last.tone, AppButtonTone.ghost);
      expect(buttons.last.size, AppButtonSize.medium);
    });

    testWidgets('Cancel blocks nobody', (tester) async {
      final blocks = FakeBlocksRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');
      await confirm(tester, strings.memberCancel);

      expect(sheet, findsNothing);
      expect(blocks.asked, isEmpty);
      expect(banner, findsNothing);
    });

    testWidgets('Block Jordan blocks them, and the banner shows "You blocked '
        'Jordan" with Unblock; no toast', (tester) async {
      final blocks = FakeBlocksRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      expect(banner, findsNothing);

      await chooseFromMenu(tester, 'Block Jordan');
      await confirm(tester, 'Block Jordan');

      expect(blocks.has(alex.id, jordan.id), isTrue);
      expect(blocks.asked, ['block ${jordan.id}']);
      expect(sheet, findsNothing);
      expect(
        find.descendant(of: banner, matching: find.text('You blocked Jordan')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: banner,
          matching: find.text(strings.memberBlockedMessage),
        ),
        findsOneWidget,
      );
      final unblock = tester.widget<AppButton>(unblockButton);
      expect(unblock.size, AppButtonSize.small);
      expect(unblock.tone, AppButtonTone.surface);
      expect(find.text(strings.memberBlockFailed('Jordan')), findsNothing);
      // Still themselves, and still in the group.
      expect(onMember(find.text('In The Usuals')), findsOneWidget);
    });

    testWidgets('the block stays: their profile opened again shows the '
        'banner', (tester) async {
      final blocks = FakeBlocksRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');
      await confirm(tester, 'Block Jordan');

      await tester.tap(topBarText(strings.tabCrew));
      await tester.pumpAndSettle();
      await openMember(tester, jordan.id);
      expect(banner, findsOneWidget);
    });

    testWidgets('the blocked person can\'t tell: Jordan sees Alex\'s profile '
        'as before, with Block in the menu', (tester) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      await pumpWith(tester, auth: FakeAuth.signedInAs(jordan), blocks: blocks);
      await openMember(tester, alex.id);

      expect(banner, findsNothing);
      await openMenu(tester);
      expect(
        [for (final row in menuRows(tester)) row.label],
        ['Block Alex', 'Report Alex'],
      );
    });

    testWidgets('Unblock removes the block, and the banner goes', (
      tester,
    ) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      expect(banner, findsOneWidget);

      await tester.tap(unblockButton);
      await tester.pumpAndSettle();

      expect(blocks.has(alex.id, jordan.id), isFalse);
      expect(blocks.asked, ['unblock ${jordan.id}']);
      expect(banner, findsNothing);
      await openMenu(tester);
      expect(menuRows(tester).first.label, 'Block Jordan');
    });

    testWidgets('Unblock can\'t be pressed twice while it sends', (
      tester,
    ) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);

      blocks.hold = Completer<void>();
      await tester.tap(unblockButton);
      await tester.pump();
      expect(tester.widget<AppButton>(unblockButton).onPressed, isNull);

      blocks.hold!.complete();
      await tester.pumpAndSettle();
      expect(blocks.asked, ['unblock ${jordan.id}']);
      expect(banner, findsNothing);
    });

    testWidgets('a block that doesn\'t save says so; Retry sends it again '
        'without asking twice', (tester) async {
      final blocks = FakeBlocksRepository()
        ..failure = const MemberActionFailure();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');
      await confirm(tester, 'Block Jordan');

      expect(find.text(strings.memberBlockFailed('Jordan')), findsOneWidget);
      expect(banner, findsNothing);
      expect(blocks.has(alex.id, jordan.id), isFalse);

      blocks.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(blocks.asked, ['block ${jordan.id}', 'block ${jordan.id}']);
      expect(blocks.has(alex.id, jordan.id), isTrue);
      expect(banner, findsOneWidget);
    });

    testWidgets('a block that never answers gives up after 10 seconds and '
        'says so', (tester) async {
      final blocks = FakeBlocksRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Block Jordan');
      blocks.hold = Completer<void>();
      await tester.tap(buttonIn(sheet, 'Block Jordan'));
      await tester.pumpAndSettle();
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pumpAndSettle();

      expect(find.text(strings.memberBlockFailed('Jordan')), findsOneWidget);
      expect(banner, findsNothing);
      blocks.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('an unblock that doesn\'t save says so and keeps the banner; '
        'Retry sends it again', (tester) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), blocks: blocks);
      await openMember(tester, jordan.id);

      blocks.failure = const MemberActionFailure();
      await tester.tap(unblockButton);
      await tester.pumpAndSettle();
      expect(find.text(strings.memberUnblockFailed('Jordan')), findsOneWidget);
      expect(banner, findsOneWidget);
      expect(tester.widget<AppButton>(unblockButton).onPressed, isNotNull);

      blocks.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(blocks.asked, ['unblock ${jordan.id}', 'unblock ${jordan.id}']);
      expect(banner, findsNothing);
    });
  });

  group('Report', () {
    testWidgets('Report asks first in the Block sheet\'s shape: "Report '
        'Jordan?", that the team will look and Jordan isn\'t told', (
      tester,
    ) async {
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex));
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Report Jordan');

      expect(inSheet('Report Jordan?'), findsOneWidget);
      expect(
        inSheet(
          'The ${AppConfig.appName} team will take a look. Jordan isn’t told.',
        ),
        findsOneWidget,
      );
      final buttons = sheetButtons(tester);
      expect([for (final b in buttons) b.label], ['Report Jordan', 'Cancel']);
      expect(buttons.first.tone, AppButtonTone.primary);
      expect(buttons.last.tone, AppButtonTone.ghost);
    });

    testWidgets('Cancel sends nothing', (tester) async {
      final reports = FakeReportsRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), reports: reports);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Report Jordan');
      await confirm(tester, strings.memberCancel);

      expect(sheet, findsNothing);
      expect(reports.sent, isEmpty);
    });

    testWidgets('Report Jordan sends it, and a toast thanks you', (
      tester,
    ) async {
      final reports = FakeReportsRepository();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), reports: reports);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Report Jordan');
      await tester.tap(buttonIn(sheet, 'Report Jordan'));
      await seeToast(tester, strings.memberReported);

      expect(reports.sent, [(reporterId: alex.id, personId: jordan.id)]);
      expect(sheet, findsNothing);
      expect(banner, findsNothing);
    });

    testWidgets('someone blocked can still be reported', (tester) async {
      final blocks = FakeBlocksRepository()..addBlock(alex.id, jordan.id);
      final reports = FakeReportsRepository();
      await pumpApp(
        tester,
        auth: FakeAuth.signedInAs(alex),
        blocks: blocks,
        reports: reports,
      );
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Report Jordan');
      await tester.tap(buttonIn(sheet, 'Report Jordan'));
      await seeToast(tester, strings.memberReported);

      expect(reports.sent, [(reporterId: alex.id, personId: jordan.id)]);
      expect(banner, findsOneWidget);
    });

    testWidgets('a report that doesn\'t send says so; Retry sends it again '
        'without asking twice', (tester) async {
      final reports = FakeReportsRepository()
        ..failure = const MemberActionFailure();
      await pumpWith(tester, auth: FakeAuth.signedInAs(alex), reports: reports);
      await openMember(tester, jordan.id);
      await chooseFromMenu(tester, 'Report Jordan');
      await confirm(tester, 'Report Jordan');

      expect(find.text(strings.memberReportFailed), findsOneWidget);
      expect(find.text(strings.memberReported), findsNothing);
      expect(reports.sent, isEmpty);

      reports.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await seeToast(tester, strings.memberReported);
      expect(sheet, findsNothing);
      expect(reports.sent, [(reporterId: alex.id, personId: jordan.id)]);
    });
  });
}
