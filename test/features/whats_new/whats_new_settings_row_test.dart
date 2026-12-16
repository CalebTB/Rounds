import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen_store.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';
import 'package:rounds/features/whats_new/whats_new_providers.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../settings/settings_test_kit.dart';
import 'whats_new_test_kit.dart';

/// Settings' What's new row (whats-new-1, Builds 4 and 11; Done when 12,
/// its behaviour; its look is the join's goldens).
void main() {
  late MemoryWhatsNewSeenStore store;
  late WhatsNewSeen seen;
  late FakeWhatsNewOpener opener;

  setUp(() {
    store = MemoryWhatsNewSeenStore('1.5.0');
    seen = WhatsNewSeen(store: store, due: true);
    opener = FakeWhatsNewOpener();
  });

  Future<void> openSettingsWith(
    WidgetTester tester,
    WhatsNewRelease? release,
  ) async {
    usePhone(tester, everydayPhone);
    final fakes =
        appOnFakes(auth: FakeAuth.signedInAs(jordan)) as ProviderScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides,
          whatsNewReleaseProvider.overrideWithValue(release),
          whatsNewSeenProvider.overrideWithValue(seen),
          whatsNewOpenerProvider.overrideWithValue(opener),
        ],
        child: fakes.child,
      ),
    );
    await tester.pumpAndSettle();
    await openSettings(tester);
  }

  Finder row() => onSettings(find.widgetWithText(AppListRow, 'What’s new'));

  testWidgets('the row says which release, in the stores\' words', (
    tester,
  ) async {
    await openSettingsWith(tester, sampleRelease());
    await tester.ensureVisible(row());
    expect(row(), findsOneWidget);
    expect(
      onSettings(find.text('See what came in ${AppConfig.appName} 1.6.')),
      findsOneWidget,
    );
  });

  testWidgets('a fixes release reads its whole version', (tester) async {
    await openSettingsWith(tester, sampleRelease(version: '1.6.1'));
    await tester.ensureVisible(row());
    expect(
      onSettings(find.text('See what came in ${AppConfig.appName} 1.6.1.')),
      findsOneWidget,
    );
  });

  testWidgets('it opens the deck from Settings and records it as seen, so '
      'the next plain open does not show it', (tester) async {
    await openSettingsWith(tester, sampleRelease());
    await tapAndSettle(tester, row());

    expect(opener.openings, hasLength(1));
    expect(opener.openings.single.fromSettings, isTrue);
    expect(opener.openings.single.release.version, '1.6.0');
    expect(seen.due, isFalse);
    expect(store.version, '1.6.0');
  });

  testWidgets('it opens again each time it is tapped', (tester) async {
    await openSettingsWith(tester, sampleRelease());
    await tapAndSettle(tester, row());
    await tapAndSettle(tester, row());
    expect(opener.openings, hasLength(2));
  });

  testWidgets('hidden when the app has no cards for its version', (
    tester,
  ) async {
    await openSettingsWith(tester, null);
    expect(row(), findsNothing);
  });
}
