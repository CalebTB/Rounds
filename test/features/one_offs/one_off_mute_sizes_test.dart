// Notifications 1 (notify-1): a one-off's Mute line in Your profile now says
// what still gets through a mute. It holds on the smallest and the largest
// phone at the largest text: every word readable and none broken, the
// switch whole.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/one_offs/screen/one_off_settings_this.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'one_off_world.dart';

Finder on<T>(Finder finder) =>
    find.descendant(of: find.byType(T), matching: finder);

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('Mute this one-off says what still gets through, on the '
        '${phone.name} at the largest text', (tester) async {
      final world = OneOffWorld(inGroup: true);
      world.lastGroup.oneOffs[sam.id] = world.housewarming;
      await world.pump(tester, phone: phone, textScale: largestTextScale);
      expect(locationOf(tester), AppRoutes.oneOffEvent);
      await openProfile(tester);
      expect(tester.takeException(), isNull);

      for (final words in [strings.oneOffMuteTitle, strings.oneOffMuteDetail]) {
        await expectReachable(tester, on<OneOffSettingsThis>(find.text(words)));
      }
      await expectReachable(
        tester,
        on<OneOffSettingsThis>(find.byType(AppSwitch)).first,
        whole: true,
      );
      // The Mute row only: the one-off's own row above it is the board's
      // and unchanged here.
      expectNoBrokenWords(
        tester,
        within: find
            .ancestor(
              of: find.text(strings.oneOffMuteDetail),
              matching: find.byType(AppListRow),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
