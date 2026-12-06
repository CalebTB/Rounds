// The launch's connection and version checks (Sprint 15): connection
// first, then version, and a server that can't be reached never locks
// anyone out (Caleb, Dec 6).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/launch_check.dart';
import 'package:rounds/core/launch/launch_check_notifier.dart';
import 'package:rounds/core/launch/launch_retrying.dart';
import 'package:rounds/core/theme/timing.dart';

import '../../support/fake_launch_versions.dart';
import '../../support/fake_online_status.dart';

const old = AppVersion(1, 0, 0);
const current = AppVersion(1, 2, 0);

ProviderContainer start({
  bool checksOn = true,
  bool onlineAtStart = true,
  bool savedPlans = false,
  FakeInstalledVersion? installed,
  FakeMinimumVersions? minimum,
  FakeOnlineStatus? online,
}) {
  final container = ProviderContainer(
    overrides: checksOn
        ? launchOverrides(
            onlineAtStart: onlineAtStart,
            savedPlans: savedPlans,
            installed: installed,
            minimum: minimum,
            online: online,
          )
        : const [],
  );
  addTearDown(container.dispose);
  return container;
}

/// The check, once its answers are in.
Future<LaunchCheck> settled(ProviderContainer container) async {
  container.read(launchCheckProvider);
  await pumpEventQueue();
  return container.read(launchCheckProvider);
}

void main() {
  test('off, as in every test, it is clear and reads nothing', () async {
    final container = start(checksOn: false);
    expect(container.read(launchCheckProvider), LaunchCheck.clear);
    expect(await settled(container), LaunchCheck.clear);
  });

  group('offline at start', () {
    test('with no plans saved, No connection, and no version check', () async {
      final minimum = FakeMinimumVersions();
      final container = start(onlineAtStart: false, minimum: minimum);
      expect(container.read(launchCheckProvider), LaunchCheck.noConnection);
      expect(await settled(container), LaunchCheck.noConnection);
      expect(minimum.reads, 0);
    });

    test('with plans saved, clear, for Home and its banner', () async {
      final minimum = FakeMinimumVersions(current);
      final container = start(
        onlineAtStart: false,
        savedPlans: true,
        installed: FakeInstalledVersion(old),
        minimum: minimum,
      );
      expect(await settled(container), LaunchCheck.clear);
      expect(minimum.reads, 0);
    });
  });

  group('online at start', () {
    test('checking, then clear at the minimum', () async {
      final container = start(
        installed: FakeInstalledVersion(current),
        minimum: FakeMinimumVersions(current),
      );
      expect(container.read(launchCheckProvider), LaunchCheck.checking);
      expect(await settled(container), LaunchCheck.clear);
    });

    test('clear above the minimum', () async {
      final container = start(
        installed: FakeInstalledVersion(current),
        minimum: FakeMinimumVersions(old),
      );
      expect(await settled(container), LaunchCheck.clear);
    });

    test('Update required below the minimum', () async {
      final container = start(
        installed: FakeInstalledVersion(old),
        minimum: FakeMinimumVersions(current),
      );
      expect(await settled(container), LaunchCheck.updateRequired);
    });

    test("asks for this phone's minimum", () async {
      final minimum = FakeMinimumVersions();
      await settled(start(minimum: minimum));
      expect(minimum.askedFor, defaultTargetPlatform);
    });

    test('a minimum that fails to load gives clear', () async {
      final container = start(
        installed: FakeInstalledVersion(old),
        minimum: FakeMinimumVersions(current)..error = Exception('down'),
      );
      expect(await settled(container), LaunchCheck.clear);
    });

    test("an installed version that can't be read gives clear", () async {
      final container = start(
        installed: FakeInstalledVersion(old)..error = Exception('no plugin'),
        minimum: FakeMinimumVersions(current),
      );
      expect(await settled(container), LaunchCheck.clear);
    });

    test('no minimum, or no installed version, gives clear', () async {
      expect(
        await settled(
          start(
            installed: FakeInstalledVersion(old),
            minimum: FakeMinimumVersions(null),
          ),
        ),
        LaunchCheck.clear,
      );
      expect(
        await settled(
          start(
            installed: FakeInstalledVersion(null),
            minimum: FakeMinimumVersions(current),
          ),
        ),
        LaunchCheck.clear,
      );
    });

    testWidgets('a minimum that never answers gives clear after the wait', (
      tester,
    ) async {
      final container = start(
        installed: FakeInstalledVersion(old),
        minimum: FakeMinimumVersions(current)
          ..waiting = Completer<AppVersion?>(),
      );
      expect(container.read(launchCheckProvider), LaunchCheck.checking);
      await tester.pump(LoadingTiming.giveUpAfter - LoadingTiming.quietFor);
      expect(container.read(launchCheckProvider), LaunchCheck.checking);
      await tester.pump(LoadingTiming.quietFor);
      expect(container.read(launchCheckProvider), LaunchCheck.clear);
    });

    test('it runs once per start of the app', () async {
      final minimum = FakeMinimumVersions();
      final container = start(minimum: minimum);
      await settled(container);
      await settled(container);
      expect(minimum.reads, 1);
    });
  });

  group('Try again', () {
    test('online now and up to date: clear', () async {
      final online = FakeOnlineStatus(online: false);
      final container = start(onlineAtStart: false, online: online);
      expect(await settled(container), LaunchCheck.noConnection);

      online.online = true;
      await container.read(launchCheckProvider.notifier).retry();
      expect(container.read(launchCheckProvider), LaunchCheck.clear);
    });

    test('online now and too old: Update required', () async {
      final online = FakeOnlineStatus(online: false);
      final container = start(
        onlineAtStart: false,
        online: online,
        installed: FakeInstalledVersion(old),
        minimum: FakeMinimumVersions(current),
      );
      expect(await settled(container), LaunchCheck.noConnection);

      online.online = true;
      await container.read(launchCheckProvider.notifier).retry();
      expect(container.read(launchCheckProvider), LaunchCheck.updateRequired);
    });

    test('still offline: No connection stays', () async {
      final container = start(
        onlineAtStart: false,
        online: FakeOnlineStatus(online: false),
      );
      expect(await settled(container), LaunchCheck.noConnection);
      await container.read(launchCheckProvider.notifier).retry();
      expect(container.read(launchCheckProvider), LaunchCheck.noConnection);
    });

    test('says it is running until the answer is in, and No connection '
        'stays meanwhile', () async {
      final minimum = FakeMinimumVersions()..waiting = Completer();
      final container = start(
        onlineAtStart: false,
        online: FakeOnlineStatus(),
        minimum: minimum,
      );
      expect(await settled(container), LaunchCheck.noConnection);
      expect(container.read(launchRetryingProvider), isFalse);

      final retry = container.read(launchCheckProvider.notifier).retry();
      await pumpEventQueue();
      expect(container.read(launchRetryingProvider), isTrue);
      expect(container.read(launchCheckProvider), LaunchCheck.noConnection);

      minimum.waiting!.complete(old);
      await retry;
      expect(container.read(launchRetryingProvider), isFalse);
      expect(container.read(launchCheckProvider), LaunchCheck.clear);
    });
  });
}
