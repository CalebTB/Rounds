import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/launch/app_version.dart';

void main() {
  group('AppVersion.tryParse', () {
    test('reads x.y.z', () {
      expect(AppVersion.tryParse('1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('10.0.12'), const AppVersion(10, 0, 12));
    });

    test('ignores a build number', () {
      expect(AppVersion.tryParse('1.0.0+14'), const AppVersion(1, 0, 0));
    });

    test('gives null for anything else', () {
      for (final text in ['', '1', '1.0', '1.0.0.0', 'v1.0.0', 'a.b.c']) {
        expect(AppVersion.tryParse(text), isNull, reason: text);
      }
    });
  });

  group('comparing', () {
    test('goes by major, then minor, then patch', () {
      const v = AppVersion(1, 2, 3);
      expect(v.isBelow(const AppVersion(2, 0, 0)), isTrue);
      expect(v.isBelow(const AppVersion(1, 3, 0)), isTrue);
      expect(v.isBelow(const AppVersion(1, 2, 4)), isTrue);
      expect(v.isBelow(const AppVersion(1, 2, 3)), isFalse);
      expect(v.isBelow(const AppVersion(1, 2, 2)), isFalse);
      expect(v.isBelow(const AppVersion(0, 9, 9)), isFalse);
    });

    test('compares numbers, not text', () {
      expect(
        const AppVersion(1, 9, 0).isBelow(const AppVersion(1, 10, 0)),
        isTrue,
      );
    });

    test('a build number makes no difference', () {
      expect(
        AppVersion.tryParse('1.0.0+3')!.isBelow(AppVersion.tryParse('1.0.0')!),
        isFalse,
      );
    });
  });
}
