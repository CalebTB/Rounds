// The wish list's text rules: a link pasted into the note moves into a
// tile, and the note keeps the rest, tidied; what "Add a link" takes; the
// site a tile shows; and the note and link name as they are saved, as
// `ss_wishes` and `check_wish_links` take them. Nothing is fetched.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/models/wish_text.dart';

const grill = 'https://www.example.com/shop/grill-set';
const socks = 'http://socks.example.org/wool?size=m';

void main() {
  group('splitPastedLinks', () {
    test('a pasted link moves into a tile and leaves the note', () {
      final split = splitPastedLinks('Something cozy $grill');
      expect(split.note, 'Something cozy');
      expect(split.links, [const WishLink(url: grill)]);
    });

    test('several links move, in the order they appear, after the tiles '
        'already there', () {
      const existing = WishLink(url: 'https://books.example/1', name: 'Book');
      final split = splitPastedLinks(
        'Grill $grill or socks $socks',
        existing: const [existing],
      );
      expect(split.note, 'Grill or socks');
      expect(split.links, [
        existing,
        const WishLink(url: grill),
        const WishLink(url: socks),
      ]);
    });

    test('a link already a tile leaves the text but isn\'t added '
        'twice', () {
      final split = splitPastedLinks(
        'Again $grill',
        existing: const [WishLink(url: grill, name: 'Grill')],
      );
      expect(split.note, 'Again');
      expect(split.links, [const WishLink(url: grill, name: 'Grill')]);
    });

    test('the punctuation ending a sentence isn\'t part of the link', () {
      for (final (text, url) in [
        ('See $grill.', grill),
        ('See $grill, thanks', grill),
        ('Is it $grill?', grill),
        ('"$grill"', grill),
        ('(see $grill)', grill),
        (
          'https://en.example.org/wiki/Fork_(tool))',
          'https://en.example.org/wiki/Fork_(tool)',
        ),
      ]) {
        expect(splitPastedLinks(text).links.single.url, url, reason: text);
      }
    });

    test('lines a link came out of are tidied, or dropped when nothing is '
        'left; other lines stay as they were', () {
      final split = splitPastedLinks(
        'Ideas:\n'
        '  - indented, kept as typed  \n'
        '$grill\n'
        'A   grill    $socks   set\n'
        '\n'
        'Thanks',
      );
      expect(
        split.note,
        'Ideas:\n'
        '  - indented, kept as typed  \n'
        'A grill set\n'
        '\n'
        'Thanks',
      );
      expect(split.links, hasLength(2));
    });

    test('text with only a link leaves an empty note', () {
      final split = splitPastedLinks('  $grill  ');
      expect(split.note, isEmpty);
      expect(split.links, [const WishLink(url: grill)]);
    });

    test('in any case of scheme, kept as written', () {
      final split = splitPastedLinks('HTTPS://Example.com/A');
      expect(split.links.single.url, 'HTTPS://Example.com/A');
    });

    test('links beyond the most a list holds stay in the note', () {
      final split = splitPastedLinks(
        '$grill $socks',
        existing: const [WishLink(url: 'https://a.example')],
        maxCount: 2,
      );
      expect(split.links.map((link) => link.url), ['https://a.example', grill]);
      expect(split.note, socks);
    });

    test('a link too long for a tile stays in the note', () {
      final long = 'https://example.com/${'a' * 30}';
      final split = splitPastedLinks('Long $long', maxUrlLength: 30);
      expect(split.links, isEmpty);
      expect(split.note, 'Long $long');
    });

    test('text with no http or https link is left as it is', () {
      for (final text in [
        'Just a note  ',
        'ftp://example.com/file',
        'example.com',
        'mailto:sam@example.test',
        'https:// spaced',
      ]) {
        final split = splitPastedLinks(text);
        expect(split.links, isEmpty, reason: text);
        expect(split.note, text.trim(), reason: text);
      }
    });
  });

  group('checkLink', () {
    String? good(String typed, {int? maxLength}) =>
        switch (checkLink(typed, maxLength: maxLength)) {
          GoodLink(:final url) => url,
          BadLink() => null,
        };
    LinkProblem? bad(String typed, {int? maxLength}) =>
        switch (checkLink(typed, maxLength: maxLength)) {
          GoodLink() => null,
          BadLink(:final problem) => problem,
        };

    test('takes an http or https link, trimmed', () {
      expect(good('  $grill '), grill);
      expect(good(socks), socks);
      expect(good('HTTP://EXAMPLE.COM'), 'HTTP://EXAMPLE.COM');
    });

    test('puts https:// in front of a site typed with no scheme', () {
      expect(good('example.com'), 'https://example.com');
      expect(
        good('www.example.com/grill?x=1'),
        'https://www.example.com/grill?x=1',
      );
    });

    test('nothing typed is empty', () {
      expect(bad(''), LinkProblem.empty);
      expect(bad('   '), LinkProblem.empty);
    });

    test('anything else is not a link', () {
      for (final typed in [
        'grill set',
        'ftp://example.com',
        'mailto:sam@example.test',
        'https://',
        'https:///path',
        'https://exa mple.com',
        'https://example.com/\u202Egrill',
        'https://example.com/\u0007',
        'localhost',
      ]) {
        expect(bad(typed), LinkProblem.notALink, reason: typed);
      }
    });

    test('longer than the limit, counted in code points, is too long', () {
      // 19 code points, the last one a gift of two UTF-16 units: 20 by
      // Dart's own length.
      const url = 'https://example.c/\u{1F381}';
      expect(url.runes.length, 19);
      expect(url.length, 20);
      expect(good(url, maxLength: 19), url);
      expect(bad(url, maxLength: 18), LinkProblem.tooLong);
    });
  });

  group('isWishLink', () {
    test('as check_wish_links has it', () {
      expect(isWishLink(grill), isTrue);
      expect(isWishLink('https://example.com'), isTrue);
      expect(isWishLink('example.com'), isFalse);
      expect(isWishLink('https://example.com/a b'), isFalse);
      expect(isWishLink('https://example.com/\u2066x'), isFalse);
    });
  });

  group('the site a tile shows', () {
    test('is the host without www.', () {
      expect(const WishLink(url: grill).site, 'example.com');
      expect(const WishLink(url: socks).site, 'socks.example.org');
      expect(
        const WishLink(url: 'HTTPS://WWW.Example.COM/A').site,
        'example.com',
      );
    });
  });

  group('tidyNote', () {
    test('trims, and keeps several lines', () {
      expect(
        tidyNote('  Cozy things\n\nNo candles  \n'),
        'Cozy things\n\nNo candles',
      );
    });

    test('is null when nothing shows', () {
      expect(tidyNote(''), isNull);
      expect(tidyNote(' \n\t '), isNull);
      expect(tidyNote('\u200B\uFEFF'), isNull);
    });
  });

  group('tidyLinkName', () {
    test('one line, its spaces closed up, trimmed', () {
      expect(tidyLinkName('  Grill \n  set '), 'Grill set');
    });

    test('null when none or nothing shows, so the tile shows the site', () {
      expect(tidyLinkName(null), isNull);
      expect(tidyLinkName('   '), isNull);
      expect(tidyLinkName('\u200D'), isNull);
    });
  });
}
