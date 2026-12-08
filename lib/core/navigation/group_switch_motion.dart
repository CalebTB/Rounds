import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one-shot signal for Motion 18's second half: another group picked,
/// from the selector, Your groups, the bell or a push (`selectGroup`). Every tab is built afresh for the new group
/// (`GroupSwitchReset`), so the new pill and the new Home learn here that
/// they arrive from a switch.
///
/// The pill peeks at [from] to crossfade from the old group's tile and
/// name; Home takes [takeHomeRise] once to rise in. A plain holder, not
/// state: nothing redraws when it changes, so it is safe to read in
/// `initState`.
class GroupSwitchMotion {
  String? _from;
  bool _homeRises = false;

  /// The group the selector switched away from, while the new pill hasn't
  /// played its crossfade.
  String? get from => _from;

  /// Set by `selectGroup` as it switches away from [fromGroupId].
  void picked(String fromGroupId) {
    _from = fromGroupId;
    _homeRises = true;
  }

  /// The crossfade has played: later pills show the group at once.
  void crossfaded() => _from = null;

  /// Whether this Home arrives from a switch, and clears it so it plays
  /// once.
  bool takeHomeRise() {
    final was = _homeRises;
    _homeRises = false;
    return was;
  }
}

/// The app's one [GroupSwitchMotion].
final groupSwitchMotionProvider = Provider<GroupSwitchMotion>(
  (ref) => GroupSwitchMotion(),
);
