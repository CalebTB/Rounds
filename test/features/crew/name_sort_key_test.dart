import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/name_sort_key.dart';

void main() {
  test('lower case, with the marks taken off Latin letters', () {
    expect(nameSortKey('Élodie'), 'elodie');
    expect(nameSortKey('ZOË'), 'zoe');
    expect(nameSortKey('Øyvind'), 'oyvind');
    expect(nameSortKey('Łukasz'), 'lukasz');
    expect(nameSortKey('Şükrü'), 'sukru');
  });

  test('a name typed decomposed sorts as the same name typed whole', () {
    expect(nameSortKey('E\u0301lodie'), nameSortKey('Élodie'));
  });

  test('Æ, Œ, ß and Þ sort as the letters they stand for', () {
    expect(nameSortKey('Æsa'), 'aesa');
    expect(nameSortKey('Œlla'), 'oella');
    expect(nameSortKey('Strauß'), 'strauss');
    expect(nameSortKey('Þóra'), 'thora');
  });

  test('a plain name, and letters outside Latin, are left as they are', () {
    expect(nameSortKey('Sam'), 'sam');
    expect(nameSortKey('Анна'), 'анна');
    expect(nameSortKey('美咲'), '美咲');
  });
}
