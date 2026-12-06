import 'app_version.dart';

/// The version of the app on this phone, for the launch's version check
/// (Sprint 15). Only the implementation knows the plugin, so tests never
/// touch it.
abstract interface class InstalledVersion {
  /// This build's version, or null when it can't be read.
  Future<AppVersion?> read();
}
