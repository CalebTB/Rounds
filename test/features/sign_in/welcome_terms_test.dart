// Welcome's terms line (MvpWelcome, Sprint 15): under Log in once the
// terms page exists, opening it in the phone's browser.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/sign_in/welcome_actions.dart';
import 'package:rounds/features/sign_in/welcome_terms.dart';

import '../../support/app_harness.dart';
import 'sign_in_test_world.dart';

final _page = Uri.parse('https://roundsapp.test/terms');

/// The terms line's words, wherever they are drawn.
Finder _line() => find.byWidgetPredicate(
  (widget) =>
      widget is RichText &&
      widget.text.toPlainText() ==
          strings.welcomeTerms(strings.welcomeTermsLink),
);

void main() {
  testWidgets('with a terms page, the line shows under Log in, with the '
      'buttons', (tester) async {
    await SignInWorld().open(tester, termsPage: _page);
    expect(_line(), findsOneWidget);
    // It arrives with the ways in, in Motion 1.
    expect(
      find.descendant(
        of: find.byType(WelcomeActions),
        matching: find.byType(WelcomeTerms),
      ),
      findsOneWidget,
    );
    final logIn = tester.getBottomLeft(find.text(strings.welcomeLogIn)).dy;
    expect(tester.getTopLeft(_line()).dy, greaterThan(logIn));
  });

  testWidgets('without one, there is no line', (tester) async {
    await SignInWorld().open(tester);
    expect(find.byType(WelcomeTerms), findsNothing);
    expect(_line(), findsNothing);
  });

  testWidgets("tapping the link opens the page in the phone's browser", (
    tester,
  ) async {
    final world = SignInWorld();
    await world.open(tester, termsPage: _page);
    await tester.tap(find.byType(WelcomeTerms));
    await tester.pumpAndSettle();
    expect(world.opener.opened, [_page]);
  });
}
