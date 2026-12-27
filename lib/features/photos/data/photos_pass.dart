import 'package:flutter/foundation.dart';

/// Whether a group may add photos, from its Rounds+ (`group_plus`). It
/// only says what to show: the server checks again when a photo is added.
///
/// The pass's own screens (`plus-1`) will read more of it than this.
@immutable
class PhotosPass {
  const PhotosPass(this.state, {this.endedAt});

  final PhotosPassState state;

  /// When it ended; null unless [state] is `lapsed`.
  final DateTime? endedAt;
}

enum PhotosPassState {
  /// The group has never had Rounds+: no photos, and nothing says so.
  never,

  /// It has it, Apple's days of grace included.
  on,

  /// It had it: photos can be seen and saved, and not added.
  lapsed,
}
