import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:rounds/core/config/minimum_version_repository.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/installed_version.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/launch/version_providers.dart';

import 'fake_online_status.dart';

/// The version on a test phone: [version], or [error] thrown.
class FakeInstalledVersion implements InstalledVersion {
  FakeInstalledVersion([this.version = const AppVersion(1, 0, 0)]);

  AppVersion? version;
  Object? error;

  @override
  Future<AppVersion?> read() async {
    final failure = error;
    if (failure != null) throw failure;
    return version;
  }
}

/// The server's minimum in a test: [minimum], [error] thrown, or, while
/// [waiting] is set, whatever it completes with, if ever. Counts each read
/// and keeps the platform last asked for.
class FakeMinimumVersions implements MinimumVersionRepository {
  FakeMinimumVersions([this.minimum = const AppVersion(1, 0, 0)]);

  AppVersion? minimum;
  Object? error;
  Completer<AppVersion?>? waiting;
  int reads = 0;
  TargetPlatform? askedFor;

  @override
  Future<AppVersion?> minimumFor(TargetPlatform platform) async {
    reads++;
    askedFor = platform;
    final answer = waiting;
    if (answer != null) return answer.future;
    final failure = error;
    if (failure != null) throw failure;
    return minimum;
  }
}

/// The launch's checks turned on, as `main.dart` does, on fakes.
List<Override> launchOverrides({
  bool onlineAtStart = true,
  bool savedPlans = false,
  FakeInstalledVersion? installed,
  FakeMinimumVersions? minimum,
  FakeOnlineStatus? online,
}) => [
  launchCheckOnProvider.overrideWithValue(true),
  onlineAtStartProvider.overrideWithValue(onlineAtStart),
  savedPlansAtStartProvider.overrideWithValue(savedPlans),
  installedVersionProvider.overrideWithValue(
    installed ?? FakeInstalledVersion(),
  ),
  minimumVersionRepositoryProvider.overrideWithValue(
    minimum ?? FakeMinimumVersions(),
  ),
  if (online != null) onlineStatusProvider.overrideWithValue(online),
];
