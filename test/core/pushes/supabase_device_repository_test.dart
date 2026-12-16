// This phone's push token on the server: the requests the device
// repository sends to register_device and forget_device, against a
// stand-in for Supabase's REST API, and its errors read by SQLSTATE alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/device_failure.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/supabase_device_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;
  late SupabaseDeviceRepository devices;

  setUp(() async {
    server = await FakePostgrest.start();
    devices = SupabaseDeviceRepository(server.client);
  });
  tearDown(() => server.stop());

  Matcher failsWith(DeviceProblem problem) => throwsA(
    isA<DeviceFailure>().having((f) => f.problem, 'problem', problem),
  );

  group('register', () {
    test(
      'calls register_device with the token, the platform and the zone',
      () async {
        server.answer = (_) => (status: 204, body: null);
        await devices.register(
          token: 'fcm-token',
          platform: PushPlatform.android,
          timeZone: 'America/New_York',
        );

        final request = server.seen.single;
        expect(request.method, 'POST');
        expect(request.target, 'rpc/register_device');
        expect(request.body, {
          'device_token': 'fcm-token',
          'device_platform': 'android',
          'device_time_zone': 'America/New_York',
        });
      },
    );

    test('with the app\'s version, passes it as the fourth argument, so '
        'crew pushes reach this phone (Chat piece 2)', () async {
      server.answer = (_) => (status: 204, body: null);
      await devices.register(
        token: 'fcm-token',
        platform: PushPlatform.ios,
        timeZone: 'America/Chicago',
        appVersion: '1.6.0',
      );
      expect(server.seen.single.body, {
        'device_token': 'fcm-token',
        'device_platform': 'ios',
        'device_time_zone': 'America/Chicago',
        'device_app_version': '1.6.0',
      });
    });

    test("an iPhone's platform is ios", () async {
      server.answer = (_) => (status: 204, body: null);
      await devices.register(
        token: 't',
        platform: PushPlatform.ios,
        timeZone: 'America/Chicago',
      );
      expect((server.seen.single.body! as Map)['device_platform'], 'ios');
    });

    test('errors are told apart by SQLSTATE, never by message', () async {
      final cases = {
        'RD001': DeviceProblem.signedOut,
        'RD002': DeviceProblem.noProfile,
        '23514': DeviceProblem.refused,
        'XX000': DeviceProblem.unreachable,
      };
      for (final MapEntry(key: code, value: problem) in cases.entries) {
        server.answer = (_) => postgrestError(code, message: 'no_profile');
        await expectLater(
          devices.register(
            token: 't',
            platform: PushPlatform.ios,
            timeZone: 'UTC',
          ),
          failsWith(problem),
          reason: code,
        );
      }
    });

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        devices.register(
          token: 't',
          platform: PushPlatform.ios,
          timeZone: 'UTC',
        ),
        failsWith(DeviceProblem.unreachable),
      );
    });
  });

  group('forget', () {
    test('calls forget_device with the token alone', () async {
      server.answer = (_) => (status: 204, body: null);
      await devices.forget('fcm-token');

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/forget_device');
      expect(request.body, {'device_token': 'fcm-token'});
    });

    test('signed out is RD001', () async {
      server.answer = (_) => postgrestError('RD001', status: 401);
      await expectLater(
        devices.forget('fcm-token'),
        failsWith(DeviceProblem.signedOut),
      );
    });
  });
}
