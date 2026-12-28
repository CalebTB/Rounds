// Leaving while you pay (plus-1 Part D, Decided 3 and 20): "Apple keeps
// charging you" in the Leave group, Delete group and Delete account sheets,
// for the one who pays for a pass that still renews and for nobody else. It
// never stops anyone.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';
import 'package:rounds/features/plus/leaving/apple_charging_line.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_auth.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_crew_repository.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/fake_plus_store.dart';
import '../../../support/fake_pushes.dart';
import '../../../support/fake_settings.dart';
import '../../../support/fake_time_zone.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../manage/manage_test_kit.dart';
import '../../settings/settings_test_kit.dart' show actionRow, openSettings;
import 'leaving_kit.dart';

enum _Sheet {
  leave,
  delete,
  account;

  /// Who opens it: only the owner can delete the group, and only someone
  /// else can leave it or go without giving it away.
  TestPerson get person => this == delete ? sam : jordan;

  String get title => switch (this) {
    leave => strings.manageLeaveTitle('The Usuals'),
    delete => strings.manageDeleteTitle('The Usuals'),
    account => strings.settingsDeleteTitle,
  };

  /// The red button.
  String get confirm => switch (this) {
    leave => strings.manageLeave,
    delete => strings.manageDelete,
    account => strings.settingsDeleteConfirm,
  };

  /// What the line says to someone who pays for The Usuals to Jan 9.
  String get detail => switch (this) {
    leave => strings.plusLeavingDetailKeeps(
      AppConfig.appName,
      'The Usuals',
      'Jan 9',
    ),
    delete => strings.plusLeavingDetail(AppConfig.appName),
    account => strings.plusLeavingAccountDetail(
      0,
      'The Usuals',
      AppConfig.appName,
    ),
  };
}

void main() {
  setUpAll(loadRoboto);

  late FakeAuth auth;
  late FakeCrewRepository crew;
  late FakePassRepository passes;
  late FakePlusStore store;
  late FakeGroupLimitsRepository limits;
  late List<String> accountCalls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    passes = FakePassRepository();
    store = FakePlusStore();
    limits = FakeGroupLimitsRepository(limits: fakePlusGroupLimits);
    accountCalls = [];
  });

  /// The signed-in person pays as [pass] says.
  void pays(GroupPass pass) {
    passes.byGroup['group-1'] = pass;
    passes.paid = pass.isBuyer && pass.renews && pass.state.isOn
        ? [(groupId: 'group-1', name: 'The Usuals')]
        : const [];
  }

  /// Opens [sheet] in The Usuals, on Nov 28, 2026, and lets it settle.
  Future<void> open(
    WidgetTester tester,
    _Sheet sheet, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    auth = FakeAuth.signedInAs(sheet.person);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    await pumpApp(
      tester,
      auth: auth,
      crew: crew,
      passes: passes,
      plusStore: store,
      groupLimits: limits,
      account: FakeAccountRepository(calls: accountCalls),
      devices: FakeDeviceRepository(),
      pushMessages: FakePushMessages(),
      pushPermission: FakePushPermission(state: PushPermissionState.allowed),
      clock: FakeClock(DateTime.utc(2026, 11, 28, 18)),
      timeZone: FakeTimeZone.central,
      phone: phone,
      textScale: textScale,
    );
    if (sheet == _Sheet.account) {
      await openSettings(tester);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
    } else {
      await openManage(tester);
      await tapAndSettle(
        tester,
        onManage(find.widgetWithText(ManageLeaveRow, sheet.confirm)),
      );
    }
    expect(find.text(sheet.title), findsOneWidget);
  }

  final title = find.text(strings.plusLeavingTitle);
  final openApple = find.widgetWithText(AppButton, strings.plusLeavingOpen);

  for (final sheet in _Sheet.values) {
    group(sheet.name, () {
      testWidgets('says Apple keeps charging the one who pays, and Open Apple '
          'opens the store, the sheet staying', (tester) async {
        pays(paidPass());
        await open(tester, sheet);

        expect(title, findsOneWidget);
        expect(find.text(sheet.detail), findsOneWidget);
        await tapAndSettle(tester, openApple);
        expect(store.managed, 1);
        expect(find.text(sheet.title), findsOneWidget);
      });

      testWidgets('a test pass says it too', (tester) async {
        pays(paidPass(test: true));
        await open(tester, sheet);
        expect(title, findsOneWidget);
      });

      for (final (who, pass) in [
        ('a group that never had Rounds+', GroupPass.never),
        ('someone else paying', paidPass(isBuyer: false)),
        ('renewal turned off', paidPass(renews: false)),
        (
          'Rounds+ that ended',
          paidPass(state: PassState.lapsed, renews: false),
        ),
      ]) {
        testWidgets('$who: the sheet as it was', (tester) async {
          pays(pass);
          await open(tester, sheet);
          expect(title, findsNothing);
          expect(openApple, findsNothing);
          expect(tester.getSize(find.byType(AppleChargingLine)).height, 0);
        });
      }

      testWidgets('a pass that can\'t be read says nothing, and the sheet '
          'still opens', (tester) async {
        pays(paidPass());
        passes.failure = const PassFailure(PassFailureKind.offline);
        await open(tester, sheet);
        expect(title, findsNothing);
      });

      testWidgets('it doesn\'t block: the red button still goes', (
        tester,
      ) async {
        pays(paidPass());
        await open(tester, sheet);
        await tapAndSettle(tester, sheetButton(sheet.confirm));
        switch (sheet) {
          case _Sheet.leave:
            expect(crew.groupOf(jordan.id), isNull);
          case _Sheet.delete:
            expect(crew.deleted, ['group-1']);
          case _Sheet.account:
            expect(accountCalls, contains('delete_account'));
        }
      });

      testWidgets('an answer that comes after the sheet opens the line over '
          'the buttons, which don\'t move', (tester) async {
        pays(paidPass());
        passes.hold = Completer<void>();
        await open(tester, sheet);
        expect(title, findsNothing);
        final button = tester.getRect(sheetButton(sheet.confirm));

        passes.hold!.complete();
        await tester.pumpAndSettle();
        expect(title, findsOneWidget);
        expect(tester.getRect(sheetButton(sheet.confirm)), button);
      });

      testWidgets('renewal turned off with Apple: the line folds away', (
        tester,
      ) async {
        pays(paidPass());
        await open(tester, sheet);
        expect(title, findsOneWidget);

        // Back from Apple's own page, before the server has heard.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        pays(paidPass(renews: false));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(title, findsNothing);
      });

      testWidgets('a pass that changes while the sheet is up is heard', (
        tester,
      ) async {
        pays(paidPass());
        await open(tester, sheet);
        pays(paidPass(renews: false));
        limits.passChanged();
        await tester.pumpAndSettle();
        expect(title, findsNothing);
      });

      testWidgets('a phone with no store has the words and no button', (
        tester,
      ) async {
        store.canBuy = false;
        pays(paidPass());
        await open(tester, sheet);
        expect(find.text(sheet.detail), findsOneWidget);
        expect(openApple, findsNothing);
      });

      testWidgets('largest text on a small phone: everything can be reached', (
        tester,
      ) async {
        pays(paidPass());
        await open(
          tester,
          sheet,
          phone: smallestPhone,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
        await expectReachable(tester, openApple, whole: true);
        await expectReachable(tester, sheetButton(sheet.confirm), whole: true);
        await expectReachable(tester, find.text(sheet.detail));
      });
    });
  }

  testWidgets('leaving in Apple\'s days of grace promises no day: they end '
      'when the buyer leaves', (tester) async {
    pays(paidPass(state: PassState.grace));
    await open(tester, _Sheet.leave);
    expect(
      find.text(strings.plusLeavingDetail(AppConfig.appName)),
      findsOneWidget,
    );
    expect(find.textContaining('keeps Rounds+'), findsNothing);
  });

  testWidgets('leaving a group while paying for another says nothing', (
    tester,
  ) async {
    passes.paid = [(groupId: 'group-2', name: 'Book Club')];
    await open(tester, _Sheet.leave);
    expect(title, findsNothing);
  });

  testWidgets('deleting your account names the first group you pay for and '
      'counts the rest', (tester) async {
    passes.paid = [
      (groupId: 'group-1', name: 'The Usuals'),
      (groupId: 'group-2', name: 'Book Club'),
      (groupId: 'group-3', name: 'Climbers'),
    ];
    await open(tester, _Sheet.account);
    expect(
      find.textContaining('You pay for The Usuals and 2 more.'),
      findsOneWidget,
    );
  });
}
