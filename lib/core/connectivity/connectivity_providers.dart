import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_plus_online_status.dart';
import 'online_status.dart';

/// Whether the phone has a connection, from the phone itself.
final onlineStatusProvider = Provider<OnlineStatus>(
  (ref) => ConnectivityPlusOnlineStatus(),
);

/// Whether the phone is online now, and each change after: it starts from
/// [OnlineStatus.isOnline], then follows [OnlineStatus.changes]. It hears
/// changes from the start, so one that lands while the first answer is
/// on its way wins over that answer.
///
/// While the first answer loads it has no value; a screen reads that as
/// online, so the offline banner never flashes as it opens.
final isOnlineProvider = StreamProvider<bool>((ref) {
  final status = ref.watch(onlineStatusProvider);
  final online = StreamController<bool>();
  var changed = false;
  final changes = status.changes.listen((value) {
    changed = true;
    online.add(value);
  });
  unawaited(
    status.isOnline().then((value) {
      if (!changed && !online.isClosed) online.add(value);
    }),
  );
  ref.onDispose(() {
    unawaited(changes.cancel());
    unawaited(online.close());
  });
  return online.stream;
});
