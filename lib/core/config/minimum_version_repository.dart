import 'package:flutter/foundation.dart';

import '../launch/app_version.dart';

/// The oldest version of the app the server still works with, per phone
/// (Sprint 15). Below it, the launch shows Update required.
abstract interface class MinimumVersionRepository {
  /// The minimum for [platform], or null when none is set or it isn't a
  /// version. Throws when it can't be read.
  Future<AppVersion?> minimumFor(TargetPlatform platform);
}
