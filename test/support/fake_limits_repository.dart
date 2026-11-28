import 'dart:async';

import 'package:rounds/core/config/limits_repository.dart';
import 'package:rounds/core/config/name_limits.dart';

/// The name limits, as `app_config` has them: 40 and 40. With [error] set
/// reading them fails; while [hold] is set it waits on it.
class FakeLimitsRepository implements LimitsRepository {
  FakeLimitsRepository({
    this.limits = const NameLimits(firstName: 40, groupName: 40),
  });

  NameLimits limits;
  Object? error;
  Completer<void>? hold;
  int reads = 0;

  @override
  Future<NameLimits> nameLimits() async {
    reads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return limits;
  }
}
