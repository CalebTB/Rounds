import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_messages.dart';
import 'push_target.dart';

/// Firebase Cloud Messaging behind [PushMessages]: APNs through FCM on
/// iPhone, FCM on Android. `main.dart` puts it in place of
/// `NoPushMessages` once Firebase has started.
///
/// A push that lands while the app is open doesn't show the phone's own
/// banner ([hideOwnBannerWhileOpen]): it comes through [arrivals], for
/// the bell and the in-app banner (Motion 9, "In-app only").
class FirebasePushMessages implements PushMessages {
  FirebasePushMessages({required this.platform, FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  @override
  final PushPlatform platform;

  final FirebaseMessaging _messaging;

  /// Keeps iPhone's own banner, sound and badge away while the app is
  /// open. Android shows none in the foreground anyway. Call once, after
  /// Firebase starts.
  Future<void> hideOwnBannerWhileOpen() =>
      _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );

  /// The FCM registration token, or null while there is none: on iPhone
  /// before APNs has given the phone its token, or when FCM can't be
  /// reached.
  ///
  /// firebase_messaging 17 marks the token calls deprecated, for its newer
  /// installation-id registration (`register()`, `onRegistered`). The
  /// token is what `send-push` sends to (FCM's v1 send, `message.token`),
  /// so the token calls stay until the server sends the newer way.
  @override
  Future<String?> token() async {
    try {
      if (platform == PushPlatform.ios &&
          await _messaging.getAPNSToken() == null) {
        return null;
      }
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } on Exception {
      return null;
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenChanges => _messaging.onTokenRefresh;

  @override
  Future<PushTarget?> openedApp() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : PushTarget.fromData(message.data);
  }

  @override
  Stream<PushTarget> get taps => FirebaseMessaging.onMessageOpenedApp
      .map((message) => PushTarget.fromData(message.data))
      .where((target) => target != null)
      .cast<PushTarget>();

  @override
  Stream<PushArrival> get arrivals => FirebaseMessaging.onMessage
      .map(pushArrivalOf)
      .where((arrival) => arrival != null)
      .cast<PushArrival>();
}

/// The in-app banner's push: what [message] is about, with the words the
/// phone would have shown. Null for a push this build can't open.
PushArrival? pushArrivalOf(RemoteMessage message) {
  final target = PushTarget.fromData(message.data);
  if (target == null) return null;
  final shown = message.notification;
  final id = message.data[PushTarget.notificationIdKey];
  return PushArrival(
    target: target,
    notificationId: id is String ? id : null,
    title: shown?.title,
    body: shown?.body,
  );
}
