// Links to photos are read together (photos-1 Part A).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/photos/data/photo_links.dart';

void main() {
  final asked = <List<String>>[];
  setUp(asked.clear);

  Future<Map<String, Uri>> read(List<String> paths) async {
    asked.add(paths);
    if (paths.contains('broken')) throw Exception('no answer');
    return {
      for (final path in paths)
        if (path != 'gone') path: Uri(path: path),
    };
  }

  test('links asked for in one moment are one request, each file once, and a '
      'file that is gone has none', () async {
    final links = PhotoLinks(read);
    expect(
      await [
        for (final p in ['a', 'gone', 'a']) links.link(p),
      ].wait,
      [Uri(path: 'a'), null, Uri(path: 'a')],
    );
    expect(asked, [
      ['a', 'gone'],
    ]);
    await links.link('a');
    expect(asked, hasLength(2));
  });

  test('a full event goes a hundred at a time', () async {
    final links = PhotoLinks(read);
    await [for (var n = 0; n < 250; n++) links.link('$n')].wait;
    expect([for (final paths in asked) paths.length], [100, 100, 50]);
  });

  test(
    'a request that fails fails its own links, and the next is fresh',
    () async {
      final links = PhotoLinks(read);
      await expectLater(links.link('broken'), throwsException);
      expect(await links.link('a'), Uri(path: 'a'));
    },
  );
}
