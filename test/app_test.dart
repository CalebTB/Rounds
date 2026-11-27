import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';

import 'support/app_harness.dart';
import 'support/fake_auth.dart';

void main() {
  testWidgets('the app opens on the light theme', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedOut());

    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.light.bg);
    expect(context.colors, AppColors.light);
    expect(context.shadows, AppShadows.light);
  });

  testWidgets('the Material and Cupertino built-in strings load', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedOut());

    final context = tester.element(find.byType(Scaffold));
    expect(MaterialLocalizations.of(context), isNotNull);
    expect(CupertinoLocalizations.of(context), isNotNull);
  });
}
