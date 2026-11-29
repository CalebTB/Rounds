import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/config/santa_limits.dart';
import '../../../core/theme/theme.dart';
import '../data/santa_failure.dart';
import '../models/wish_list.dart';
import '../models/wish_text.dart';

/// Saves a whole wish list: null when it saved, or why not.
typedef SaveWish = Future<SantaProblem?> Function(WishList wish);

/// Your wish list as you edit it on the Secret Santa screen: the note's
/// text and the link tiles, saved behind you with no Save button.
///
/// The note saves `WishTiming.saveAfter` after the last key, or at once
/// when you leave it ([saveNow]); a link added or removed saves at once.
/// Saves run one after another, and only what differs from the last one
/// saved is sent. When one fails, [onFailed] hears why; what you wrote
/// stays, and the next change or a Retry sends it again.
///
/// A link pasted into the note moves out into a tile ([noteChanged]):
/// only text that arrived in one go, a jump of more than one character, is
/// looked at, never each key, so a link being typed isn't split half way.
class WishDraft extends ChangeNotifier {
  WishDraft({
    required WishList saved,
    required SaveWish save,
    required SantaLimits? Function() limits,
  }) : _saved = saved,
       _save = save,
       _limits = limits,
       links = List.unmodifiable(saved.links),
       note = TextEditingController(text: saved.note ?? '') {
    _was = note.text;
  }

  final TextEditingController note;

  /// The link tiles, in the order they were added.
  List<WishLink> links;

  /// Hears why a save failed.
  ValueChanged<SantaProblem>? onFailed;

  final SaveWish _save;
  final SantaLimits? Function() _limits;
  WishList _saved;
  late String _was;
  Timer? _wait;
  bool _saving = false;
  bool _again = false;
  bool _disposed = false;

  /// The wish list as it stands, as it would be saved.
  WishList get current => WishList(note: tidyNote(note.text), links: links);

  /// Whether another link fits: fewer than the limit, or the limits
  /// haven't loaded (the server has the last word).
  bool get canAddLink {
    final most = _limits()?.links;
    return most == null || links.length < most;
  }

  /// Whether [url] is already a tile.
  bool hasLink(String url) => links.any((link) => link.url == url);

  /// The note's text changed as you typed or pasted: moves any link that
  /// arrived in one go into a tile, and saves after a pause.
  void noteChanged(String text) {
    if (note.text.length - _was.length > 1) _movePasted(_was, note.value);
    _was = note.text;
    _wait?.cancel();
    _wait = Timer(WishTiming.saveAfter, () => unawaited(saveNow()));
  }

  /// Adds [link] as the last tile and saves.
  void addLink(WishLink link) {
    links = List.unmodifiable([...links, link]);
    notifyListeners();
    unawaited(saveNow());
  }

  /// Removes [link]'s tile and saves.
  void removeLink(WishLink link) {
    links = List.unmodifiable([
      for (final kept in links)
        if (kept != link) kept,
    ]);
    notifyListeners();
    unawaited(saveNow());
  }

  /// Saves what has changed since the last save, now.
  Future<void> saveNow() async {
    _wait?.cancel();
    _wait = null;
    if (_saving) {
      _again = true;
      return;
    }
    final wish = current;
    if (wish == _saved) return;
    _saving = true;
    SantaProblem? problem;
    try {
      problem = await _save(wish);
    } on Exception {
      // The app is closing under a save that was on its way.
      problem = SantaProblem.unreachable;
    }
    _saving = false;
    if (problem == null) {
      _saved = wish;
    } else if (!_disposed) {
      onFailed?.call(problem);
    }
    if (_again) {
      _again = false;
      await saveNow();
    }
  }

  /// Moves the links in what was inserted between [was] and [now] out
  /// into tiles, leaving the rest of the note as it was.
  void _movePasted(String was, TextEditingValue now) {
    final text = now.text;
    final most = math.min(was.length, text.length);
    var start = 0;
    while (start < most && was.codeUnitAt(start) == text.codeUnitAt(start)) {
      start++;
    }
    var end = 0;
    while (end < most - start &&
        was.codeUnitAt(was.length - 1 - end) ==
            text.codeUnitAt(text.length - 1 - end)) {
      end++;
    }
    final inserted = text.substring(start, text.length - end);
    final limits = _limits();
    final split = splitPastedLinks(
      inserted,
      existing: links,
      maxCount: limits?.links,
      maxUrlLength: limits?.linkUrl,
    );
    if (split.note == inserted && split.links.length == links.length) return;
    final before = text.substring(0, start);
    final after = text.substring(text.length - end);
    note.value = TextEditingValue(
      text: '$before${split.note}$after',
      selection: TextSelection.collapsed(
        offset: before.length + split.note.length,
      ),
    );
    if (split.links.length != links.length) {
      links = List.unmodifiable(split.links);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    // Whatever was waiting to save goes now: the save outlives the screen.
    if (_wait != null || current != _saved) unawaited(saveNow());
    _wait?.cancel();
    note.dispose();
    super.dispose();
  }
}
