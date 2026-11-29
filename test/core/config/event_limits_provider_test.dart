import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/limits_providers.dart';

import '../../support/fake_limits_repository.dart';

void main() {
  test('the event form reads the limits from the repository, once', () async {
    final limits = FakeLimitsRepository();
    final container = ProviderContainer(
      overrides: [limitsRepositoryProvider.overrideWithValue(limits)],
    );
    addTearDown(container.dispose);

    expect(await container.read(eventLimitsProvider.future), fakeEventLimits);
    await container.read(eventLimitsProvider.future);
    expect(limits.eventReads, 1);
  });

  test('when they can\'t be read there is no value, so a field has no '
      'maximum, and it isn\'t tried again by itself', () async {
    final limits = FakeLimitsRepository()..error = Exception('offline');
    final container = ProviderContainer(
      overrides: [limitsRepositoryProvider.overrideWithValue(limits)],
    );
    addTearDown(container.dispose);
    container.listen(eventLimitsProvider, (_, _) {});

    await expectLater(
      container.read(eventLimitsProvider.future),
      throwsException,
    );
    expect(container.read(eventLimitsProvider).value?.title, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(limits.eventReads, 1);
  });
}
