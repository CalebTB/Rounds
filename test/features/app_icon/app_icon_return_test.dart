// The return to Standard (plus-2 Part B, Done when: "a lapse returns …
// the icon to the standard one"): when Rounds opens wearing another icon
// and the server says none of the person's groups has Rounds+, the phone
// goes back to its first icon. It stays while Rounds+ is on, and while
// the server can't be asked.
import 'dart:ui' show AppLifecycleState;

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'app_icon_kit.dart';

void main() {
  final sam = testPeople[0];

  FakePhoneAppIcon wearing(AppIconChoice choice) =>
      FakePhoneAppIcon(name: choice.phoneName);

  Future<void> open(
    WidgetTester tester,
    FakePhoneAppIcon phone,
    FakeAppIconRepository server, {
    FakeAuth? auth,
  }) => pumpApp(
    tester,
    auth: auth ?? FakeAuth.signedInAs(sam),
    overrides: appIconOn(phone, server),
  );

  /// The app goes to the back and comes to the front again.
  Future<void> reopen(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('once Rounds+ has ended, opening Rounds puts Standard back', (
    tester,
  ) async {
    final phone = wearing(AppIconChoice.coral);
    await open(tester, phone, FakeAppIconRepository());

    expect(phone.changes, [null]);
    expect(phone.name, isNull);
  });

  testWidgets('the icon stays while a group has Rounds+', (tester) async {
    final phone = wearing(AppIconChoice.coral);
    await open(tester, phone, FakeAppIconRepository(every: true));

    expect(phone.changes, isEmpty);
    expect(phone.name, 'AppIconCoral');
  });

  testWidgets('it ends while Rounds is in the back: the next time it comes '
      'to the front, Standard is back', (tester) async {
    final phone = wearing(AppIconChoice.party);
    final server = FakeAppIconRepository(every: true);
    await open(tester, phone, server);
    expect(phone.changes, isEmpty);

    server.every = false;
    await reopen(tester);
    expect(phone.changes, [null]);
  });

  testWidgets('it ends with the picker still open, in front or behind another '
      'tab: the next open asks again, not what the picker knew', (
    tester,
  ) async {
    for (final behind in [false, true]) {
      final phone = wearing(AppIconChoice.coral);
      final server = FakeAppIconRepository(every: true);
      await open(tester, phone, server);
      await openAppIcon(tester);
      if (behind) {
        await tester.tap(
          find.descendant(
            of: find.byType(AppTabBar),
            matching: find.text(strings.tabCrew),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(phone.changes, isEmpty);

      server.every = false;
      await reopen(tester);
      expect(phone.changes, [null], reason: 'behind: $behind');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a server that can\'t be asked leaves the icon alone, and the '
      'next open asks again', (tester) async {
    final phone = wearing(AppIconChoice.mono);
    final server = FakeAppIconRepository()..failure = StateError('offline');
    await open(tester, phone, server);
    expect(phone.changes, isEmpty);
    expect(phone.name, 'AppIconMono');

    server.failure = null;
    await reopen(tester);
    expect(phone.changes, [null]);
  });

  testWidgets('a phone on Standard is never asked about, or changed', (
    tester,
  ) async {
    final phone = FakePhoneAppIcon();
    final server = FakeAppIconRepository();
    await open(tester, phone, server);
    await reopen(tester);

    expect(server.asked, 0);
    expect(phone.changes, isEmpty);
  });

  testWidgets('a phone that can\'t swap its icon is left alone', (
    tester,
  ) async {
    final phone = FakePhoneAppIcon(can: false, name: 'AppIconCoral');
    final server = FakeAppIconRepository();
    await open(tester, phone, server);

    expect(server.asked, 0);
    expect(phone.changes, isEmpty);
  });

  testWidgets('if the phone refuses the swap back, the next open tries '
      'again', (tester) async {
    final phone = wearing(AppIconChoice.daylight)..refuses = true;
    await open(tester, phone, FakeAppIconRepository());
    expect(phone.name, 'AppIconDaylight');
    expect(tester.takeException(), isNull);

    phone.refuses = false;
    await reopen(tester);
    expect(phone.changes, [null]);
  });

  testWidgets('signed out, nothing is asked and nothing changes', (
    tester,
  ) async {
    final phone = wearing(AppIconChoice.midnight);
    final server = FakeAppIconRepository();
    await open(tester, phone, server, auth: FakeAuth.signedOut());

    expect(server.asked, 0);
    expect(phone.changes, isEmpty);
  });
}
