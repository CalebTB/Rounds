import 'package:supabase_flutter/supabase_flutter.dart';

import 'device_failure.dart';
import 'device_repository.dart';
import 'push_messages.dart';

/// This phone's push token on the server, through the server functions
/// `register_device` and `forget_device` (the `create_pushes` migration;
/// `register_device` takes the app's version from the `crew_chat` one).
/// The phone has no grant on `device_tokens` itself.
///
/// Errors come back as a [DeviceFailure], read by SQLSTATE alone.
class SupabaseDeviceRepository implements DeviceRepository {
  SupabaseDeviceRepository(this._client);

  final SupabaseClient _client;

  static const _register = 'register_device';
  static const _forget = 'forget_device';

  @override
  Future<void> register({
    required String token,
    required PushPlatform platform,
    required String timeZone,
    String? appVersion,
  }) => _call(_register, {
    'device_token': token,
    'device_platform': platform.serverName,
    'device_time_zone': timeZone,
    'device_app_version': ?appVersion,
  });

  @override
  Future<void> forget(String token) => _call(_forget, {'device_token': token});

  Future<void> _call(String function, Map<String, Object?> params) async {
    try {
      await _client.rpc<void>(function, params: params);
    } on PostgrestException catch (error) {
      throw DeviceFailure(deviceProblemForCode(error.code));
    } on Exception {
      throw const DeviceFailure(DeviceProblem.unreachable);
    }
  }
}
