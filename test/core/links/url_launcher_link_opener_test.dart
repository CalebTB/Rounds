// The link opener hands only web links and messages to the phone: a wish
// list's tile opens http and https, Text it opens sms, and every other
// scheme is refused before it leaves the app.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/url_launcher_link_opener.dart';

void main() {
  test('an http or https link, or an sms message, goes to the phone', () async {
    final launched = <Uri>[];
    final opener = UrlLauncherLinkOpener(
      launch: (link) async {
        launched.add(link);
        return true;
      },
    );
    for (final link in [
      'https://example.com/grill',
      'HTTP://example.com',
      'sms:?body=Join%20us',
    ]) {
      expect(await opener.open(Uri.parse(link)), isTrue);
    }
    expect(launched, hasLength(3));
  });

  test('anything else is refused and never reaches the phone', () async {
    final launched = <Uri>[];
    final opener = UrlLauncherLinkOpener(
      launch: (link) async {
        launched.add(link);
        return true;
      },
    );
    for (final link in [
      'tel:5551234',
      'mailto:sam@example.com',
      'file:///etc/hosts',
      'javascript:alert(1)',
      'intent://scan#Intent;scheme=zxing;end',
      'example.com/no-scheme',
    ]) {
      expect(await opener.open(Uri.parse(link)), isFalse, reason: link);
    }
    expect(launched, isEmpty);
  });

  test('a phone that throws is a link that could not open', () async {
    final opener = UrlLauncherLinkOpener(
      launch: (_) async => throw Exception('no browser'),
    );
    expect(await opener.open(Uri.parse('https://example.com')), isFalse);
  });
}
