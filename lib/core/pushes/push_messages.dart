import 'push_target.dart';

/// Which phone a push token belongs to, as `device_tokens.platform` names
/// it.
enum PushPlatform {
  ios('ios'),
  android('android');

  const PushPlatform(this.serverName);

  final String serverName;
}

/// The phone's push service: its token, and the pushes that arrive or are
/// tapped. Firebase Cloud Messaging for both phones (APNs through FCM on
/// iPhone), behind this so the app runs, and tests run, without it.
///
/// Until the Firebase project exists the app uses `NoPushMessages`: no
/// token, no pushes. The bell's list still fills from the server.
abstract interface class PushMessages {
  /// This phone, for `device_tokens.platform`.
  PushPlatform get platform;

  /// This phone's push token, or null when there is none: no Firebase yet,
  /// or pushes not allowed.
  Future<String?> token();

  /// A new token, when the push service replaces this phone's.
  Stream<String> get tokenChanges;

  /// The push whose tap opened the app from closed, once. Null when the
  /// app was opened any other way.
  Future<PushTarget?> openedApp();

  /// A push tapped while the app was in the background.
  Stream<PushTarget> get taps;

  /// A push that arrived while the app is open: the bell rings and the
  /// banner drops in (Motion 9), instead of the phone's own banner.
  Stream<PushArrival> get arrivals;
}

/// No push service: what the app uses until Firebase is set up, and when
/// it can't start.
class NoPushMessages implements PushMessages {
  const NoPushMessages({required this.platform});

  @override
  final PushPlatform platform;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokenChanges => const Stream.empty();

  @override
  Future<PushTarget?> openedApp() async => null;

  @override
  Stream<PushTarget> get taps => const Stream.empty();

  @override
  Stream<PushArrival> get arrivals => const Stream.empty();
}
