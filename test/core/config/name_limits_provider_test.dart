import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/config/name_limits.dart';

import '../../support/fake_limits_repository.dart';

void main() {
  test('the fields read the limits from the repository, once', () async {
    final limits = FakeLimitsRepository();
    final container = ProviderContainer(
      overrides: [limitsRepositoryProvider.overrideWithValue(limits)],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(nameLimitsProvider.future),
      const NameLimits(firstName: 40, groupName: 40, circleName: 40),
    );
    await container.read(nameLimitsProvider.future);
    expect(limits.reads, 1);
  });

  test(
    'when they can\'t be read it fails, and isn\'t tried again by itself',
    () async {
      final limits = FakeLimitsRepository()..error = Exception('offline');
      final container = ProviderContainer(
        overrides: [limitsRepositoryProvider.overrideWithValue(limits)],
      );
      addTearDown(container.dispose);
      container.listen(nameLimitsProvider, (_, _) {});

      await expectLater(
        container.read(nameLimitsProvider.future),
        throwsException,
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(limits.reads, 1);
    },
  );
}
