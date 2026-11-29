import 'dart:async';

import 'package:rounds/core/config/event_limits.dart';
import 'package:rounds/core/config/limits_repository.dart';
import 'package:rounds/core/config/name_limits.dart';

/// The event limits `app_config` has (Sprint 2, decision 16).
const fakeEventLimits = EventLimits(
  title: 60,
  placeName: 60,
  address: 200,
  note: 500,
);

/// The limits, as `app_config` has them: names 40 and 40, and
/// [fakeEventLimits]. With [error] set reading them fails; while [hold] is
/// set it waits on it.
class FakeLimitsRepository implements LimitsRepository {
  FakeLimitsRepository({
    this.limits = const NameLimits(firstName: 40, groupName: 40),
    this.events = fakeEventLimits,
  });

  NameLimits limits;
  EventLimits events;
  Object? error;
  Completer<void>? hold;
  int reads = 0;
  int eventReads = 0;

  @override
  Future<NameLimits> nameLimits() async {
    reads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return limits;
  }

  @override
  Future<EventLimits> eventLimits() async {
    eventReads++;
    await hold?.future;
    final failure = error;
    if (failure != null) throw failure;
    return events;
  }
}
