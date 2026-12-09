import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'setup_status.dart';

/// Where the app sends someone, from who is signed in and where they stand.
enum SetupStage {
  /// Nobody is signed in: Welcome, or "You've been signed out".
  signedOut,

  /// Finding out whether they have a profile and a group: the quiet
  /// loading place.
  checking,

  /// That couldn't be found out: the error state with Try again.
  failed,

  /// No profile yet: Your profile.
  needsProfile,

  /// A profile but no group: Join or start a group.
  needsGroup,

  /// A profile and a group, or a one-off (Sprint 17): the tabs.
  ready,
}

/// The stage for [personId], the signed-in person (null when signed out),
/// given the setup gate's [status].
///
/// What is known about this person wins, even while it is looked up again
/// or after a later look-up failed. A status for someone else is ignored.
SetupStage setupStageOf({
  required String? personId,
  required AsyncValue<SetupStatus?> status,
}) {
  if (personId == null) return SetupStage.signedOut;
  final known = status.value;
  if (known != null && known.personId == personId) {
    if (!known.hasProfile) return SetupStage.needsProfile;
    return known.hasPlace ? SetupStage.ready : SetupStage.needsGroup;
  }
  if (status.hasError && !status.isLoading) return SetupStage.failed;
  return SetupStage.checking;
}
