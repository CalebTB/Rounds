// Event links (Sprint 17): rounds://e/<CODE>?g=<token>, and the web
// page's own link on the domain.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/event_links.dart';

void main() {
  final scheme = AppConfig.linkScheme;

  test('reads the code and the guest token', () {
    expect(EventLinks.read(Uri.parse('$scheme://e/ABCD2345?g=tok-1')), (
      code: 'ABCD2345',
      token: 'tok-1',
    ));
  });

  test('reads a code with no token, in any case', () {
    expect(EventLinks.read(Uri.parse('$scheme://e/abcd2345')), (
      code: 'ABCD2345',
      token: null,
    ));
    expect(EventLinks.read(Uri.parse('$scheme://e/ABCD2345?g=')), (
      code: 'ABCD2345',
      token: null,
    ));
  });

  test('leaves other links alone', () {
    for (final link in [
      '$scheme://join/ABCD2345',
      '$scheme://e/ABCD234',
      '$scheme://e/ABCD2340',
      '$scheme://e/ABCD2345/more',
      'https://example.com/e/ABCD2345',
    ]) {
      expect(EventLinks.read(Uri.parse(link)), isNull, reason: link);
    }
  });

  test('builds the link it reads', () {
    expect(EventLinks.read(EventLinks.build('WXYZ6789'))?.code, 'WXYZ6789');
  });
}
