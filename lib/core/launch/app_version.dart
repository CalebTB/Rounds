import 'package:flutter/foundation.dart';

/// A version as `major.minor.patch`, such as `1.2.0`, for the launch's
/// version check (Sprint 15). A build number after `+` is ignored: the
/// minimum names releases, not builds.
@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final _shape = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');

  /// [text] as a version, or null when it isn't `x.y.z` with an optional
  /// `+build`.
  static AppVersion? tryParse(String text) {
    final match = _shape.firstMatch(text.split('+').first.trim());
    if (match == null) return null;
    return AppVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// Whether this version is older than [other].
  bool isBelow(AppVersion other) => compareTo(other) < 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
