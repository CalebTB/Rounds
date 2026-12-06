import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/minimum_version_repository.dart';
import 'installed_version.dart';

/// The version on this phone (`PackageInfoInstalledVersion`), told by
/// `main.dart`. Untold, as in every test, it can't be read: the launch
/// check runs only when `main.dart` turns it on, with this told too.
final installedVersionProvider = Provider<InstalledVersion>(
  (ref) => throw UnimplementedError('main.dart tells the installed version'),
);

/// The server's minimum (`SupabaseMinimumVersionRepository`), told by
/// `main.dart`. Untold, as in every test, it can't be read, so nothing
/// here reaches Supabase before `main.dart` says so.
final minimumVersionRepositoryProvider = Provider<MinimumVersionRepository>(
  (ref) => throw UnimplementedError('main.dart tells the minimum version'),
);
