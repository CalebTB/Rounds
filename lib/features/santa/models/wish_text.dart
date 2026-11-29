import 'wish_list.dart';

/// The wish list's text rules, in the app, as `ss_wishes` and
/// `check_wish_links` have them on the server. Nothing here fetches
/// anything from a site.

/// Why a typed link can't be a tile.
enum LinkProblem {
  /// Nothing typed, once trimmed.
  empty,

  /// Not an http or https link with a site: a space inside it, a
  /// text-direction control, another scheme, or no host.
  notALink,

  /// Longer than `wish_link_url_max_length`.
  tooLong,
}

/// What [checkLink] made of what was typed.
sealed class LinkCheck {
  const LinkCheck();
}

/// A link that can be a tile, as it will be saved.
class GoodLink extends LinkCheck {
  const GoodLink(this.url);

  final String url;
}

/// A link that can't be a tile, and why.
class BadLink extends LinkCheck {
  const BadLink(this.problem);

  final LinkProblem problem;
}

/// What "Add a link" takes: [typed], trimmed. A link typed with no scheme
/// whose site has a dot, such as "example.com/grill", gets `https://` in
/// front. [maxLength] is `SantaLimits.linkUrl`, in code points, or null
/// while the limits load (the server still has the last word).
LinkCheck checkLink(String typed, {int? maxLength}) {
  final trimmed = typed.trim();
  if (trimmed.isEmpty) return const BadLink(LinkProblem.empty);
  final url = _schemeless.hasMatch(trimmed) ? 'https://$trimmed' : trimmed;
  if (!isWishLink(url)) return const BadLink(LinkProblem.notALink);
  if (maxLength != null && url.runes.length > maxLength) {
    return const BadLink(LinkProblem.tooLong);
  }
  return GoodLink(url);
}

/// Whether [url] is a link the server takes as a tile, length aside: it
/// starts `http://` or `https://`, in any case, with a site after it, and
/// has no space, control or text-direction character anywhere.
bool isWishLink(String url) {
  if (!_scheme.hasMatch(url)) return false;
  if (_spaceOrControl.hasMatch(url) || _direction.hasMatch(url)) return false;
  final uri = Uri.tryParse(url);
  return uri != null && uri.host.isNotEmpty;
}

/// [text] with each http or https link in it moved out into a tile: what
/// happens when a link is pasted into the note.
///
/// The links go after [existing], in the order they appear; one already
/// there leaves the text but isn't added twice. A link that can't be a
/// tile ([isWishLink], [maxUrlLength]), and any beyond [maxCount] links in
/// all, stays in the text. Trailing punctuation, such as the full stop
/// ending a sentence, isn't part of a link.
///
/// The note keeps the rest of [text]. A line a link came out of is tidied:
/// its spaces closed up, and the line dropped if nothing is left of it.
/// Lines with no link are as they were. Call it with text that arrived in
/// one go, a paste, not on each key, or a link is split out half typed.
({String note, List<WishLink> links}) splitPastedLinks(
  String text, {
  List<WishLink> existing = const [],
  int? maxCount,
  int? maxUrlLength,
}) {
  final links = [...existing];
  final urls = {for (final link in existing) link.url};
  final lines = <String>[];
  for (final line in text.split('\n')) {
    var moved = false;
    final kept = line.replaceAllMapped(_linkInText, (found) {
      final whole = found[0]!;
      final url = _withoutTrailing(whole);
      final rest = whole.substring(url.length);
      final fits = maxUrlLength == null || url.runes.length <= maxUrlLength;
      if (!isWishLink(url) || !fits) return whole;
      if (urls.contains(url)) {
        moved = true;
        return rest;
      }
      if (maxCount != null && links.length >= maxCount) return whole;
      urls.add(url);
      links.add(WishLink(url: url));
      moved = true;
      return rest;
    });
    if (!moved) {
      lines.add(line);
      continue;
    }
    final tidied = kept.replaceAll(_spacesInLine, ' ').trim();
    if (tidied.isNotEmpty) lines.add(tidied);
  }
  return (note: lines.join('\n').trim(), links: links);
}

/// The note as it is saved: trimmed, and null when nothing that shows is
/// left (`ss_wishes_note_trimmed`, `ss_wishes_note_visible`).
String? tidyNote(String text) {
  final trimmed = text.trim();
  return _showsSomething(trimmed) ? trimmed : null;
}

/// A link's name as it is saved: on one line, its spaces closed up,
/// trimmed, and null when nothing that shows is left, so the tile shows
/// the site.
String? tidyLinkName(String? name) {
  if (name == null) return null;
  final tidied = name.replaceAll(_anySpaces, ' ').trim();
  return _showsSomething(tidied) ? tidied : null;
}

bool _showsSomething(String text) => _visible.hasMatch(text);

/// [found] without the punctuation a sentence puts after a link, and
/// without a closing bracket the link doesn't open.
String _withoutTrailing(String found) {
  var url = found;
  while (url.isNotEmpty) {
    final last = url[url.length - 1];
    if (_trailing.contains(last)) {
      url = url.substring(0, url.length - 1);
      continue;
    }
    final open = _closes[last];
    if (open != null && _count(url, open) < _count(url, last)) {
      url = url.substring(0, url.length - 1);
      continue;
    }
    break;
  }
  return url;
}

int _count(String text, String char) => char.allMatches(text).length;

const _trailing = '.,;:!?\'"\u2019\u201D';
const _closes = {')': '(', ']': '[', '}': '{'};

final _scheme = RegExp(r'^https?://[^/?#\s]+', caseSensitive: false);

/// Something with a dot before its first slash and no scheme or space:
/// "example.com" or "example.com/grill".
final _schemeless = RegExp(r'^[^\s/?#:@]+\.[^\s/?#:@]+([/?#]\S*)?$');

final _linkInText = RegExp(r'https?://[^\s<>]+', caseSensitive: false);

final _spaceOrControl = RegExp(r'[\s\x00-\x1F\x7F-\x9F]');

final _direction = RegExp('[\u202A-\u202E\u2066-\u2069]');

final _spacesInLine = RegExp(r'[ \t]{2,}');

final _anySpaces = RegExp(r'\s+');

/// A character that shows: not a space, nor one of the invisible
/// characters the server's `_visible` checks leave out.
final _visible = RegExp(
  '[^\\s\u00AD\u0300-\u036F\u061C\u115F\u1160\u17B4\u17B5\u180B-\u180F'
  '\u1AB0-\u1AFF\u1DC0-\u1DFF\u200B-\u200F\u2060-\u206F\u20D0-\u20FF'
  '\u2800\u3164\uFE00-\uFE0F\uFE20-\uFE2F\uFEFF\uFFA0'
  '\u{E0000}-\u{E007F}\u{E0100}-\u{E01EF}]',
  unicode: true,
);
