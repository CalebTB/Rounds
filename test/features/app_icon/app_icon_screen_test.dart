// The app icon picker (V2AppIconPick, V2AppIconPicked; plus-2 Part B) and
// Settings' row to it: a member of a group with Rounds+ picks from the
// five, on a phone that can swap its icon, and a person without it sees
// neither the row nor the picker (hidden-1, Done when 2).
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/app_icon/app_icon_row.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/settings/settings_screen.dart';
import 'package:rounds/features/settings/settings_app_icon_row.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/memory_group_plus.dart';
import '../../support/router_path.dart';
import '../home/home_support.dart' show HomeCrew, groupOf, usuals;
import '../settings/settings_test_kit.dart' show onSettings, openSettings;
import 'app_icon_kit.dart';

void main() {
  final sam = testPeople[0];

  Future<void> pump(
    WidgetTester tester,
    FakePhoneAppIcon phone,
    FakeAppIconRepository server, {
    MemoryGroupPlus? remembered,
    HomeCrew? crew,
  }) => pumpApp(
    tester,
    auth: FakeAuth.signedInAs(sam),
    crew: crew,
    groupLimits: server.limits,
    groupPlus: remembered,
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

    testWidgets('has no App icon row while none of the person’s groups has '
        'Rounds+', (tester) async {
      final server = FakeAppIconRepository();
      await pump(tester, FakePhoneAppIcon(), server);
      await openSettings(tester);
      expect(find.text(strings.settingsAppIcon), findsNothing);
      // It takes no room: Calendar feed sits where it did.
      expect(tester.getSize(find.byType(SettingsAppIconRow)).height, 0);
    });

    testWidgets('the row comes by itself as Rounds+ starts, and goes as it '
        'ends', (tester) async {
      final server = FakeAppIconRepository();
      await pump(tester, FakePhoneAppIcon(), server);
      await openSettings(tester);
      expect(find.text(strings.settingsAppIcon), findsNothing);

      server.nowEvery(true);
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsAppIcon), findsOneWidget);

      server.nowEvery(false);
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsAppIcon), findsNothing);
    });

    testWidgets('one group with Rounds+ is enough for the row, whichever is '
        'selected', (tester) async {
      final world = BoardWorld(moreGroups: true);
      world.groupLimits.byGroup[world.workFriends!] = fakePlusGroupLimits;
      await world.pump(
        tester,
        withGroups: true,
        overrides: appIconOn(
          FakePhoneAppIcon(),
          FakeAppIconRepository(groups: {world.workFriends!}),
        ),
      );
      await openSettings(tester);
      expect(find.text(strings.settingsAppIcon), findsOneWidget);
    });

    testWidgets('the row is there from what the phone remembers, before the '
        'server has answered', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final (:crew, :groupId) = groupOf(auth, testPeople);
      final server = FakeAppIconRepository(every: true);
      server.limits.hold = Completer<void>();
      await pump(
        tester,
        FakePhoneAppIcon(),
        server,
        crew: crew,
        remembered: MemoryGroupPlus({
          MemoryGroupPlus.keyFor(sam.id, groupId): true,
        }),
      );
      await openSettings(tester);
      expect(find.text(strings.settingsAppIcon), findsOneWidget);
      server.limits.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsAppIcon), findsOneWidget);
    });

    testWidgets('a phone that can’t swap its icon asks nothing for the row', (
      tester,
    ) async {
      final server = FakeAppIconRepository(every: true);
      await pump(tester, FakePhoneAppIcon(can: false), server);
      final before = server.limits.reads.length;
      await openSettings(tester);
      expect(server.limits.reads, hasLength(before));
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

    testWidgets('another pick sends the last one\'s toast away, so its '
        'Retry can\'t undo it', (tester) async {
      final phone = FakePhoneAppIcon()..refuses = true;
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);
      await tapIcon(tester, AppIconChoice.coral);
      await tester.pumpAndSettle();
      expect(find.text(strings.appIconFailed), findsOneWidget);

      phone.refuses = false;
      await tapIcon(tester, AppIconChoice.mono);
      await tester.pumpAndSettle();
      expect(find.text(strings.appIconFailed), findsNothing);
      expect(phone.changes, ['AppIconMono']);
      expect(markOf(tester, AppIconChoice.mono), AppIconMarkKind.on);
    });

    testWidgets('Retry still works back on Settings', (tester) async {
      final phone = FakePhoneAppIcon()..refuses = true;
      await pump(tester, phone, FakeAppIconRepository(every: true));
      await openAppIcon(tester);
      await tapIcon(tester, AppIconChoice.coral);
      await tester.pumpAndSettle();
      await tester.tap(topBarText(strings.appIconBack));
      await tester.pumpAndSettle();
      expect(find.byType(AppIconScreen), findsNothing);

      phone.refuses = false;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(phone.changes, ['AppIconCoral']);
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
    void expectInSettings(WidgetTester tester) {
      expect(find.byType(AppIconScreen), findsNothing);
      expect(find.byType(SettingsScreen).hitTestable(), findsOneWidget);
      expect(find.text(strings.settingsAppIcon), findsNothing);
      expect(tester.takeException(), isNull);
    }

    testWidgets('the picker opened anyway goes back to Settings, and shows '
        'no icon on the way', (tester) async {
      await pump(tester, FakePhoneAppIcon(), FakeAppIconRepository());
      await openAppIcon(tester, settle: false);
      while (tester.binding.hasScheduledFrame) {
        expect(find.byType(AppIconRow), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expectInSettings(tester);
    });

    testWidgets('Rounds+ ends while the picker is open: it goes back to '
        'Settings, showing what it did until it has gone', (tester) async {
      final phone = FakePhoneAppIcon();
      final server = FakeAppIconRepository(every: true);
      await pump(tester, phone, server);
      await openAppIcon(tester);
      await tapIcon(tester, AppIconChoice.coral);

      server.nowEvery(false);
      // As it starts to leave.
      while (ModalRoute.of(
        tester.element(find.byType(AppIconScreen)),
      )!.isCurrent) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 16));
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.on);
      expect(onAppIcon(find.text(strings.appIconFoot(usuals))), findsOneWidget);
      await tester.pumpAndSettle();
      expectInSettings(tester);
      // The icon goes back as Rounds next opens (`AppIconReturnCheck`).
      expect(phone.changes, ['AppIconCoral']);
    });

    testWidgets('a pull down that finds Rounds+ over goes back too', (
      tester,
    ) async {
      final server = FakeAppIconRepository(every: true);
      await pump(tester, FakePhoneAppIcon(), server);
      await openAppIcon(tester);
      // It ran out by time: nothing was sent.
      server.every = false;
      await tester.fling(
        onAppIcon(find.text(strings.appIconTitle)),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppIconScreen), findsNothing);
      expect(find.byType(SettingsScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('ends behind another tab: the page in front stays, and the '
        'picker has gone when its tab is back', (tester) async {
      final server = FakeAppIconRepository(every: true);
      await pump(tester, FakePhoneAppIcon(), server);
      await openAppIcon(tester);
      Finder tab(String label) => find.descendant(
        of: find.byType(AppTabBar),
        matching: find.text(label),
      );
      await tester.tap(tab(strings.tabCrew));
      await tester.pumpAndSettle();
      final path = routerPath(tester);
      server.nowEvery(false);
      await tester.pumpAndSettle();
      expect(routerPath(tester), path);

      // A tab left on Your profile or a page over it comes back on its root.
      await tester.tap(tab(strings.tabHome));
      await tester.pumpAndSettle();
      expect(find.byType(AppIconScreen), findsNothing);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it ends in the group the line names while another still '
        'has it: the picker stays, and names that one', (tester) async {
      final world = BoardWorld(moreGroups: true);
      final both = {world.groupId, world.workFriends!};
      for (final id in both) {
        world.groupLimits.byGroup[id] = fakePlusGroupLimits;
      }
      final server = FakeAppIconRepository(groups: {...both});
      await world.pump(
        tester,
        withGroups: true,
        overrides: appIconOn(FakePhoneAppIcon(), server),
      );
      await openAppIcon(tester);
      expect(onAppIcon(find.text(strings.appIconFoot(usuals))), findsOneWidget);

      server.groups.remove(world.groupId);
      world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
      await tester.pumpAndSettle();
      expect(
        onAppIcon(find.text(strings.appIconFoot('Work Friends'))),
        findsOneWidget,
      );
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
      await openAppIcon(tester);
      expect(server.asked, greaterThan(first));
      expect(markOf(tester, AppIconChoice.coral), AppIconMarkKind.off);
    });
  });
}
