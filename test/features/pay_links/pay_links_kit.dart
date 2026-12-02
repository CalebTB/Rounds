import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_profile_repository.dart';

final taylor = testPeople[6];

/// Taylor, signed in with a profile and no group yet, on Pay links over
/// Your profile, as its Continue leaves her.
class PayLinksWorld {
  PayLinksWorld() : auth = FakeAuth.signedInAs(taylor) {
    profiles = FakeProfileRepository(withProfile: [taylor.id]);
    crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      profiles: profiles,
    );
    money = FakeMoneyRepository(me: () => auth.current?.id);
  }

  final FakeAuth auth;
  late final FakeProfileRepository profiles;
  late final FakeCrewRepository crew;
  late final FakeMoneyRepository money;

  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await pumpApp(
      tester,
      auth: auth,
      profiles: profiles,
      crew: crew,
      money: money,
      phone: phone,
      textScale: textScale,
    );
    routerOf(tester).go(AppRoutes.profile);
    await tester.pumpAndSettle();
    routerOf(tester).go(AppRoutes.payLinksAfterProfile);
    await tester.pumpAndSettle();
  }
}

GoRouter routerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(App)),
).read(routerProvider);

Finder get payLinksScreen => find.byType(PayLinksScreen);

/// The text of the field labelled [label].
Finder fieldOf(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(EditableText),
);

Finder get continueButton =>
    find.descendant(of: payLinksScreen, matching: find.byType(AppButton));

Finder get skip => find.text(strings.payLinksSkip);
