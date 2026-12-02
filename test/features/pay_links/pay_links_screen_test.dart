// Pay links, step 2 of 3 (MvpPay): Venmo, Cash App and Zelle, with Skip;
// Continue saves what is filled in and goes on to Join or start a group.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../support/app_harness.dart';
import 'pay_links_kit.dart';

void main() {
  testWidgets('MvpPay: step 2 of 3, back to Your profile, Skip, the heading '
      'and its line, the three fields, who sees them, and Continue', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final world = PayLinksWorld();
    await world.open(tester);

    expect(payLinksScreen, findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(2, 3)), findsOneWidget);
    expect(
      find.bySemanticsLabel(strings.topBarBack(strings.profileName)),
      findsOneWidget,
    );
    expect(skip, findsOneWidget);
    expect(find.text(strings.payLinksTitle), findsOneWidget);
    expect(find.text(strings.payLinksNote(AppConfig.appName)), findsOneWidget);
    expect(fieldOf(strings.payLinksVenmo), findsOneWidget);
    expect(fieldOf(strings.payLinksCashApp), findsOneWidget);
    expect(fieldOf(strings.payLinksZelle), findsOneWidget);
    for (final mark in [
      strings.payLinksVenmoMark,
      strings.payLinksCashAppMark,
      strings.payLinksZelleMark,
    ]) {
      expect(find.text(mark), findsOneWidget, reason: mark);
    }
    expect(find.text(strings.payLinksWhoSees), findsOneWidget);
    expect(
      tester.widget<AppButton>(continueButton).label,
      strings.payLinksContinue,
    );
    semantics.dispose();
  });

  testWidgets('Skip goes on to Join or start, saving nothing', (tester) async {
    final world = PayLinksWorld();
    await world.open(tester);
    await tester.enterText(fieldOf(strings.payLinksVenmo), 'taylor');

    await tester.tap(skip);
    await tester.pumpAndSettle();
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(3, 3)), findsOneWidget);
    expect(world.money.savedPayLinks, isEmpty);
  });

  testWidgets('Continue with nothing filled in goes on, saving nothing', (
    tester,
  ) async {
    final world = PayLinksWorld();
    await world.open(tester);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
    expect(world.money.savedPayLinks, isEmpty);
  });

  testWidgets('Continue saves what is filled in, the @ and \$ off, and goes '
      'on; Join\'s back arrow returns with it all still there', (tester) async {
    final world = PayLinksWorld();
    await world.open(tester);
    await tester.enterText(fieldOf(strings.payLinksVenmo), '@taylor-r');
    await tester.enterText(fieldOf(strings.payLinksCashApp), r'$taylorr');
    await tester.enterText(fieldOf(strings.payLinksZelle), ' 555 0100 ');
    await tester.pump();

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(world.money.savedPayLinks, [
      const PayLinks(venmo: 'taylor-r', cashApp: 'taylorr', zelle: '555 0100'),
    ]);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);

    await tester.tap(find.byType(TopBarBackArrow));
    await tester.pumpAndSettle();
    expect(payLinksScreen, findsOneWidget);
    expect(
      tester
          .widget<EditableText>(fieldOf(strings.payLinksVenmo))
          .controller
          .text,
      '@taylor-r',
    );

    await tester.tap(find.byType(TopBarBackArrow));
    await tester.pumpAndSettle();
    expect(find.byType(YourProfileScreen), findsOneWidget);
  });

  testWidgets('while it saves Continue shows the loader and "Saving"', (
    tester,
  ) async {
    final world = PayLinksWorld();
    await world.open(tester);
    await tester.enterText(fieldOf(strings.payLinksVenmo), 'taylor');
    world.money.hold = Completer<void>();

    await tester.tap(continueButton);
    await tester.pump();
    final button = tester.widget<AppButton>(continueButton);
    expect(button.loading, isTrue);
    expect(button.loadingLabel, strings.payLinksSaving);

    world.money.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
  });

  testWidgets('a save that fails says so with Retry, keeps what is typed, '
      'and Retry saves and goes on', (tester) async {
    final world = PayLinksWorld();
    await world.open(tester);
    await tester.enterText(fieldOf(strings.payLinksVenmo), 'taylor');
    world.money.failure = MoneyFailureKind.offline;

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text(strings.payLinksSaveFailed), findsOneWidget);
    expect(payLinksScreen, findsOneWidget);
    expect(
      tester
          .widget<EditableText>(fieldOf(strings.payLinksVenmo))
          .controller
          .text,
      'taylor',
    );

    world.money.failure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.money.savedPayLinks, [const PayLinks(venmo: 'taylor')]);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
  });

  testWidgets('each field stops at pay_link_max_length', (tester) async {
    final world = PayLinksWorld();
    await world.open(tester);
    await tester.enterText(fieldOf(strings.payLinksZelle), 'z' * 120);
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(fieldOf(strings.payLinksZelle))
          .controller
          .text,
      hasLength(100),
    );
  });
}
