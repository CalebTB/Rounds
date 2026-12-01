import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device_repository.dart';
import 'notify_ask_store.dart';
import 'push_messages.dart';
import 'push_permission.dart';
import 'push_target.dart';

/// The phone's push service. `NoPushMessages` until Firebase is set up;
/// `main.dart` overrides it with the Firebase one when Firebase starts.
final pushMessagesProvider = Provider<PushMessages>(
  (ref) => NoPushMessages(
    platform: defaultTargetPlatform == TargetPlatform.iOS
        ? PushPlatform.ios
        : PushPlatform.android,
  ),
);

/// The phone's own notification permission and prompt.
final pushPermissionProvider = Provider<PushPermission>(
  (ref) => throw UnimplementedError('pushPermissionProvider'),
);

/// Whether this phone has shown Allow notifications.
final notifyAskStoreProvider = Provider<NotifyAskStore>(
  (ref) => throw UnimplementedError('notifyAskStoreProvider'),
);

/// This phone's push token on the server.
final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => throw UnimplementedError('deviceRepositoryProvider'),
);

/// Each push that arrives while the app is open. The bell rings and the
/// in-app banner drops in on each (Motion 9).
final pushArrivalsProvider = StreamProvider<PushArrival>(
  (ref) => ref.watch(pushMessagesProvider).arrivals,
);
