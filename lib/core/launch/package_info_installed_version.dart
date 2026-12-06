import 'package:package_info_plus/package_info_plus.dart';

import 'app_version.dart';
import 'installed_version.dart';

/// [InstalledVersion] on `package_info_plus`: the version name the store
/// build carries, pubspec's `version` without its build number.
class PackageInfoInstalledVersion implements InstalledVersion {
  const PackageInfoInstalledVersion();

  @override
  Future<AppVersion?> read() async {
    final info = await PackageInfo.fromPlatform();
    return AppVersion.tryParse(info.version);
  }
}
