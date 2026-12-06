import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../connectivity/connectivity_providers.dart';
import '../theme/timing.dart';
import 'launch_check.dart';
import 'launch_providers.dart';
import 'launch_retrying.dart';
import 'version_providers.dart';

/// The launch's connection and version checks, once per start of the app
/// (Sprint 15): connection first, then version; sign-in comes after, in
/// the router. Its inputs are read, never watched, so it never runs again
/// on its own, not even when the app comes back from the background.
///
/// - Off (`launchCheckOnProvider`, as in every test): clear.
/// - Offline at start: clear with plans saved on the phone, so Home opens
///   with its offline banner; otherwise No connection. The version isn't
///   checked offline.
/// - Online at start: checking, then Update required when this build is
///   below the server's minimum, otherwise clear. Any failure, a wait past
///   `LoadingTiming.giveUpAfter`, or a version that can't be read is clear
///   too (Caleb, Dec 6): a server that can't be reached never locks anyone
///   out.
class LaunchCheckNotifier extends Notifier<LaunchCheck> {
  @override
  LaunchCheck build() {
    if (!ref.read(launchCheckOnProvider)) return LaunchCheck.clear;
    if (!ref.read(onlineAtStartProvider)) return _offline();
    unawaited(
      _version().then((next) {
        if (ref.mounted) state = next;
      }),
    );
    return LaunchCheck.checking;
  }

  /// No connection's Try again: asks the phone again whether it is online,
  /// then follows the same rules. No connection stays, its button loading
  /// (`launchRetryingProvider`), until the answer is in.
  Future<void> retry() async {
    if (ref.read(launchRetryingProvider)) return;
    final retrying = ref.read(launchRetryingProvider.notifier)
      ..set(running: true);
    try {
      final next = await _online() ? await _version() : _offline();
      if (ref.mounted) state = next;
    } finally {
      if (ref.mounted) retrying.set(running: false);
    }
  }

  LaunchCheck _offline() => ref.read(savedPlansAtStartProvider)
      ? LaunchCheck.clear
      : LaunchCheck.noConnection;

  /// The phone's answer now; a phone that can't say counts as online, as
  /// at start.
  Future<bool> _online() async {
    try {
      return await ref.read(onlineStatusProvider).isOnline();
    } on Object {
      return true;
    }
  }

  Future<LaunchCheck> _version() async {
    try {
      final installed = ref.read(installedVersionProvider);
      final minimum = ref.read(minimumVersionRepositoryProvider);
      final (have, least) = await (
        installed.read(),
        minimum.minimumFor(defaultTargetPlatform),
      ).wait.timeout(LoadingTiming.giveUpAfter);
      if (have == null || least == null) return LaunchCheck.clear;
      return have.isBelow(least)
          ? LaunchCheck.updateRequired
          : LaunchCheck.clear;
    } on Object {
      return LaunchCheck.clear;
    }
  }
}

final launchCheckProvider = NotifierProvider<LaunchCheckNotifier, LaunchCheck>(
  LaunchCheckNotifier.new,
);
