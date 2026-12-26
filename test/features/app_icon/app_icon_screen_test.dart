// The app icon picker (V2AppIconPick, V2AppIconPicked, V2AppIconLocked;
// plus-2 Part B): a member of a group with Rounds+ picks from the five, a
// person without it sees them locked, and Settings' row leads there on a
// phone that can swap its icon.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/app_icon/app_icon_locked_card.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/settings/settings_app_icon_row.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../home/home_support.dart' show usuals;
import '../settings/settings_test_kit.dart' show onSettings, openSettings;
import 'app_icon_kit.dart';

void main() {
  final sam = testPeople[0];

  Future<void> pump(
    WidgetTester tester,
    FakePhoneAppIcon phone,
    FakeAppIconRepository server,
  ) => pumpApp(
    tester,
    auth: FakeAuth.signedInAs(sam),
    overrides: appIconOn(phone, server),
  );

  group('Settings', () {
    testWidgets('has App icon under Appearance, naming the icon on now', (
      tester,
    ) async {
      final phone = FakePhoneAppIcon(name: AppIconChoice.party.phoneName);
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openSettings(tester);

      final row = onSettings(find.byType(SettingsAppIconRow));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row, matching: find.text(strings.settingsAppIcon)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text(strings.appIconParty)),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(row).dy,
        greaterThanOrEqualTo(
          tester
              .getBottomLeft(
                onSettings(find.text(strings.settingsAppearanceNote)),
              )
              .dy,
        ),
      );

      await tester.tap(
        find.descendant(of: row, matching: find.byType(AppListRow)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppIconScreen), findsOneWidget);
      expect(topBarText(strings.appIconBack), findsOneWidget);
    });

    testWidgets('has no App icon row on a phone that can\'t swap its icon', (
      tester,
    ) async {
      await pump(
        tester,
        FakePhoneAppIcon(can: false),
        FakeAppIconRepository(every: true),
      );
      await openSettings(tester);
      expect(find.text(strings.settingsAppIcon), findsNothing);
    });
  });

  group('With Rounds+', () {
    testWidgets('lists Standard, on now, and the five to pick from', (
      tester,
    ) async {
      await pump(
        tester,
        FakePhoneAppIcon(),
        FakeAppIconRepository(every: true),
      );
      await openAppIcon(tester);

      expect(onAppIcon(find.text(strings.appIconTitle)), findsOneWidget);
      expect(
        onAppIcon(find.text(strings.appIconStandardDetail)),
        findsOneWidget,
      );
      expect(markOf(tester, AppIconChoice.standard), AppIconMarkKind.on);
      for (final choice in AppIconChoice.values.skip(1)) {
        expect(onAppIcon(find.text(choice.label(strings))), findsOneWidget);
        expect(markOf(tester, choice), AppIconMarkKind.off);
      }
      expect(onAppIcon(find.text(strings.appIconFoot(usuals))), findsOneWidget);
      expect(find.byType(AppIconLockedCard), findsNothing);
    });

    testWidgets('a tap swaps the phone\'s icon and moves the check', (
      tester,
    ) async {
      final phone = FakePhoneAppIcon();
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);

      await tapIcon(tester, AppIconChoice.coral);
      expect(phone.changes, ['AppIconCoral']);
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.on);
      expect(markOf(tester, AppIconChoice.standard), AppIconMarkKind.off);

      // The icon on now does nothing when tapped again.
      await tapIcon(tester, AppIconChoice.coral);
      expect(phone.changes, ['AppIconCoral']);

      // Back to Standard is the phone's first icon: no name.
      await tapIcon(tester, AppIconChoice.standard);
      expect(phone.changes, ['AppIconCoral', null]);
      expect(markOf(tester, AppIconChoice.standard), AppIconMarkKind.on);
    });

    testWidgets('the check moves at once, before the phone has answered', (
      tester,
    ) async {
      final phone = FakePhoneAppIcon()..hold = Completer<void>();
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);

      await tapIcon(tester, AppIconChoice.mono);
      expect(markOf(tester, AppIconChoice.mono), AppIconMarkKind.on);
      expect(phone.changes, isEmpty);

      // A second tap while the phone is still swapping waits its turn.
      await tapIcon(tester, AppIconChoice.party);
      expect(markOf(tester, AppIconChoice.mono), AppIconMarkKind.on);

      phone.hold!.complete();
      await tester.pumpAndSettle();
      expect(phone.changes, ['AppIconMono']);
    });

    testWidgets('Settings wears the new icon on the way back', (tester) async {
      final phone = FakePhoneAppIcon();
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);
      await tapIcon(tester, AppIconChoice.midnight);

      await tester.tap(topBarText(strings.appIconBack));
      await tester.pumpAndSettle();
      final row = onSettings(find.byType(SettingsAppIconRow));
      expect(
        find.descendant(of: row, matching: find.text(strings.appIconMidnight)),
        findsOneWidget,
      );
    });

    testWidgets('if the phone refuses, the check goes back and a toast says '
        'so, with Retry', (tester) async {
      final phone = FakePhoneAppIcon()..refuses = true;
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);

      await tapIcon(tester, AppIconChoice.daylight);
      await tester.pumpAndSettle();
      expect(markOf(tester, AppIconChoice.daylight), AppIconMarkKind.off);
      expect(markOf(tester, AppIconChoice.standard), AppIconMarkKind.on);
      expect(find.text(strings.appIconFailed), findsOneWidget);

      phone.refuses = false;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(phone.changes, ['AppIconDaylight']);
      expect(markOf(tester, AppIconChoice.daylight), AppIconMarkKind.on);
    });

    testWidgets('a swap the phone made but answered with an error counts: '
        'the check stays and no toast shows', (tester) async {
      final phone = FakePhoneAppIcon()..swapsThenErrors = true;
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);

      await tapIcon(tester, AppIconChoice.party);
      await tester.pumpAndSettle();
      expect(phone.name, 'AppIconParty');
      expect(markOf(tester, AppIconChoice.party), AppIconMarkKind.on);
      expect(find.text(strings.appIconFailed), findsNothing);
    });

    testWidgets('one group with Rounds+ is enough, and the line names it', (
      tester,
    ) async {
      final world = BoardWorld(moreGroups: true);
      final server = FakeAppIconRepository(groups: {world.workFriends!});
      await world.pump(
        tester,
        withGroups: true,
        overrides: appIconOn(FakePhoneAppIcon(), server),
      );
      await openAppIcon(tester);

      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.off);
      expect(
        onAppIcon(find.text(strings.appIconFoot('Work Friends'))),
        findsOneWidget,
      );
    });

    testWidgets('a screen reader hears which icon is on', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        FakePhoneAppIcon(name: AppIconChoice.coral.phoneName),
        FakeAppIconRepository(every: true),
      );
      await openAppIcon(tester);

      expect(
        find.bySemanticsLabel(strings.appIconOnNow(strings.appIconCoral)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(strings.appIconMono), findsOneWidget);
      handle.dispose();
    });
  });

  group('Without Rounds+', () {
    testWidgets('the five show locked, under the Rounds+ card', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, FakePhoneAppIcon(), FakeAppIconRepository());
      await openAppIcon(tester);

      expect(markOf(tester, AppIconChoice.standard), AppIconMarkKind.on);
      for (final choice in AppIconChoice.values.skip(1)) {
        expect(markOf(tester, choice), AppIconMarkKind.locked);
        expect(
          find.bySemanticsLabel(
            strings.appIconLockedLabel(choice.label(strings)),
          ),
          findsOneWidget,
        );
      }
      final card = find.byType(AppIconLockedCard);
      expect(
        find.descendant(of: card, matching: find.text(strings.appIconPlusChip)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(strings.appIconLockedBody),
        ),
        findsOneWidget,
      );
      expect(find.text(strings.appIconFoot(usuals)), findsNothing);
      handle.dispose();
    });

    testWidgets('a locked icon can\'t be picked: it leads where See Rounds+ '
        'does', (tester) async {
      final phone = FakePhoneAppIcon();
      await pump(tester, phone, FakeAppIconRepository());
      await openAppIcon(tester);

      await tester.ensureVisible(iconRow(AppIconChoice.party));
      await tester.pumpAndSettle();
      await tester.tap(iconRow(AppIconChoice.party));
      await tester.pumpAndSettle();
      expect(phone.changes, isEmpty);
      expect(find.byType(ManageScreen), findsOneWidget);
    });

    testWidgets('See Rounds+ opens Group settings, and back returns here', (
      tester,
    ) async {
      await pump(tester, FakePhoneAppIcon(), FakeAppIconRepository());
      await openAppIcon(tester);

      final see = find.widgetWithText(AppButton, strings.appIconSeePlus).first;
      await tester.ensureVisible(see);
      await tester.pumpAndSettle();
      await tester.tap(see);
      await tester.pumpAndSettle();
      expect(find.byType(ManageScreen), findsOneWidget);

      await tester.tap(topBarText(strings.appIconTitle));
      await tester.pumpAndSettle();
      expect(find.byType(ManageScreen), findsNothing);
      expect(find.byType(AppIconScreen), findsOneWidget);
    });

    testWidgets('an icon picked while Rounds+ was on keeps its check, and '
        'Standard can still be picked', (tester) async {
      // The return to Standard is the app's on its next open; a phone
      // that is already open shows what it wears.
      final phone = FakePhoneAppIcon(name: AppIconChoice.coral.phoneName);
      final server = FakeAppIconRepository(every: true);
      await pump(tester, phone, server);
      server.every = false;
      await openAppIcon(tester);

      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.on);
      expect(markOf(tester, AppIconChoice.mono), AppIconMarkKind.locked);
      await tapIcon(tester, AppIconChoice.standard);
      expect(phone.changes, [null]);
      await tester.pumpAndSettle();
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.locked);
    });
  });

  group('Loading', () {
    testWidgets('when the server can\'t be asked, it says so, and Try again '
        'asks again', (tester) async {
      final server = FakeAppIconRepository(every: true)
        ..failure = StateError('offline');
      await pump(tester, FakePhoneAppIcon(), server);
      await openAppIcon(tester);

      expect(find.text(strings.appIconLoadFailedTitle), findsOneWidget);
      expect(iconRow(AppIconChoice.coral), findsNothing);

      server.failure = null;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.off);
    });

    testWidgets('it asks again each time it opens', (tester) async {
      final server = FakeAppIconRepository(every: true);
      await pump(tester, FakePhoneAppIcon(), server);
      await openAppIcon(tester);
      final first = server.asked;

      await tester.tap(topBarText(strings.appIconBack));
      await tester.pumpAndSettle();
      server.every = false;
      await openAppIcon(tester);
      expect(server.asked, greaterThan(first));
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.locked);
    });
  });
}
