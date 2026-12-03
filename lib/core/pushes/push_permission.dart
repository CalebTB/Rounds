/// Where the phone's own notification permission stands for Rounds.
enum PushPermissionState {
  /// Pushes are allowed.
  allowed,

  /// Not decided yet: the phone's own prompt can still be shown.
  askable,

  /// Turned off, and the phone won't show its prompt again. Only the
  /// phone's Settings can turn them on (Settings' banner, Sprint 11).
  blocked,
}

/// The phone's own notification permission and its own prompt (build rule
/// 5), through `permission_handler` (Sprint 6, decision 1), so the prompt
/// works before Firebase is set up.
///
/// Features read it through `pushPermissionProvider`, so a test puts a
/// fake in its place.
abstract interface class PushPermission {
  /// Where it stands now, read afresh each time.
  Future<PushPermissionState> status();

  /// Shows the phone's own prompt when it is [PushPermissionState.askable],
  /// and returns where it stands after. Never called by "Not now".
  Future<PushPermissionState> request();

  /// Opens the phone's own Settings page for Rounds, where pushes turned
  /// off for good can be turned back on (Settings' Turn on, Sprint 11,
  /// decision 9). The answer is read afresh when the app comes back.
  Future<void> openSettings();
}
