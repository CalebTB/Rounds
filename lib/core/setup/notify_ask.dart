import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pushes/push_permission.dart';
import '../pushes/push_providers.dart';
import '../state/no_retry.dart';

/// Where Allow notifications (MvpNotify) stands on this phone, for the
/// router: it shows once, after setup or at the next open for someone set
/// up before Sprint 6.
enum NotifyAsk {
  /// Still being found out. The router waits where it is.
  unknown,

  /// Not answered yet, and the phone's prompt can still be shown: a set-up
  /// person goes to Allow notifications.
  pending,

  /// Answered, or nothing to ask: pushes are already allowed, or blocked
  /// so only Settings can turn them on.
  settled,
}

/// Whether Allow notifications is still to be shown on this phone: true
/// when it was never answered and the phone's permission is still
/// askable. Already allowed or blocked, it isn't shown, and it isn't
/// recorded as answered either, so it can show if the permission is ever
/// reset.
///
/// Found out once per run; answering it ([answered]) settles it.
class NotifyAskGate extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    if (await ref.watch(notifyAskStoreProvider).asked()) return false;
    final permission = await ref.watch(pushPermissionProvider).status();
    return permission == PushPermissionState.askable;
  }

  /// Turn on or Not now was tapped: records it on the phone, and lets the
  /// router go on to Home, even when the phone can't keep the record.
  Future<void> answered() async {
    try {
      await ref.read(notifyAskStoreProvider).markAsked();
    } catch (_) {
      // Asked again at the next open, at worst.
    }
    state = const AsyncData(false);
  }
}

final notifyAskGateProvider = AsyncNotifierProvider<NotifyAskGate, bool>(
  NotifyAskGate.new,
  retry: noAutomaticRetry,
);

/// Where Allow notifications stands now. A look-up that failed counts as
/// settled: nobody is stopped on their way to Home by it.
final notifyAskProvider = Provider<NotifyAsk>((ref) {
  final gate = ref.watch(notifyAskGateProvider);
  if (gate.hasError) return NotifyAsk.settled;
  final pending = gate.value;
  if (pending == null) return NotifyAsk.unknown;
  return pending ? NotifyAsk.pending : NotifyAsk.settled;
});
