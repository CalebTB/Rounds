import 'push_messages.dart';

/// This phone's push token on the server (`device_tokens`), through the
/// server functions `register_device` and `forget_device`. Only this knows
/// them.
abstract interface class DeviceRepository {
  /// Records [token] as the signed-in person's, with this phone's
  /// [platform] and the IANA name of the [timeZone] it is in now, so a
  /// time written in a push matches the phone it lands on. A token another
  /// person had moves to the caller. Called whenever the app opens.
  ///
  /// With [appVersion], this build's version as `major.minor.patch`, the
  /// server sends this phone only the pushes its version can open (Chat
  /// piece 2: crew, headcount and poll pushes from 1.6.0). Without it the
  /// phone counts as older than every version.
  Future<void> register({
    required String token,
    required PushPlatform platform,
    required String timeZone,
    String? appVersion,
  });

  /// Removes [token] from the signed-in person, before they sign out, so
  /// the next person on this phone gets nothing of theirs.
  Future<void> forget(String token);
}
