import 'dart:async';
import 'dart:math';

/// Reads links to files in as few requests as it can: a grid's tiles each
/// ask for their own, and those asked for in the same moment go together.
class PhotoLinks {
  PhotoLinks(this._read);

  /// Reads the links to up to [atOnce] files, by path, leaving out any it
  /// can't give.
  final Future<Map<String, Uri>> Function(List<String> paths) _read;

  /// The most files in one request.
  static const atOnce = 100;

  var _asked = <String, Completer<Uri?>>{};

  /// The link to the file at [path], or null when it is gone. Fails as the
  /// request it went in does.
  Future<Uri?> link(String path) {
    if (_asked.isEmpty) scheduleMicrotask(_readAsked);
    return (_asked[path] ??= Completer()).future;
  }

  void _readAsked() {
    final asked = _asked;
    _asked = {};
    final paths = [...asked.keys];
    for (var from = 0; from < paths.length; from += atOnce) {
      final some = paths.sublist(from, min(from + atOnce, paths.length));
      unawaited(_answer(some, asked));
    }
  }

  Future<void> _answer(
    List<String> paths,
    Map<String, Completer<Uri?>> asked,
  ) async {
    try {
      final links = await _read(paths);
      for (final path in paths) {
        asked[path]!.complete(links[path]);
      }
    } on Exception catch (error, stack) {
      for (final path in paths) {
        asked[path]!.completeError(error, stack);
      }
    }
  }
}
