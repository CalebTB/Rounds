// Photo links last hours (review S-04, Sprint 16.7), and are made again
// when the app comes back after half their life, so a photo still shows
// after the app has been open longer than a link lasts.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/photos/photo_link_renewal.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/features/crew/group_photo_store.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_profile_photos.dart';

/// Puts the app away and brings it back, as the phone does.
void awayAndBack(WidgetTester tester) {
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
}

void main() {
  test('a link lasts hours, not a week, and is made again before it runs '
      'out', () {
    expect(profilePhotoLinkLife, photoLinkLife);
    expect(groupPhotoLinkLife, photoLinkLife);
    expect(photoLinkLife, lessThanOrEqualTo(const Duration(hours: 6)));
    expect(photoLinkRenewAfter, lessThan(photoLinkLife));
  });

  testWidgets('coming back after the renew time makes the link again; '
      'coming back sooner keeps it', (tester) async {
    final clock = FakeClock(DateTime.utc(2026, 12, 9, 8));
    final store = FakeProfilePhotoStore();
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        profilePhotoStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    final kept = container.listen(
      profilePhotoLinkProvider('sam/photo-1.jpg'),
      (_, _) {},
    );
    addTearDown(kept.close);
    await container.read(profilePhotoLinkProvider('sam/photo-1.jpg').future);
    expect(store.linked, ['sam/photo-1.jpg']);

    clock.current = clock.current.add(
      photoLinkRenewAfter - const Duration(minutes: 1),
    );
    awayAndBack(tester);
    await container.read(profilePhotoLinkProvider('sam/photo-1.jpg').future);
    expect(store.linked, hasLength(1), reason: 'still young: kept');

    clock.current = clock.current.add(photoLinkLife);
    awayAndBack(tester);
    await container.read(profilePhotoLinkProvider('sam/photo-1.jpg').future);
    expect(store.linked, hasLength(2), reason: 'old: made again');
  });
}
