import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/pay_links.dart';

void main() {
  const links = PayLinks(
    venmo: 'jordan-k',
    cashApp: 'jordank',
    zelle: 'jordan@example.com',
  );

  test('shows Venmo with an @ and Cash App with a dollar sign', () {
    expect(links.venmoShown, '@jordan-k');
    expect(links.cashAppShown, r'$jordank');
    expect(const PayLinks.none().isEmpty, isTrue);
    expect(links.isEmpty, isFalse);
  });

  test('Venmo opens with the person, the amount and the note', () {
    final link = links.venmoPayLink(1800, 'Cabin + groceries')!;
    expect(link.scheme, 'https');
    expect(link.host, 'venmo.com');
    expect(link.path, '/u/jordan-k');
    expect(link.queryParameters, {
      'txn': 'pay',
      'amount': '18',
      'note': 'Cabin + groceries',
    });
  });

  test('Cash App opens with the person and the amount', () {
    expect(
      links.cashAppPayLink(1250).toString(),
      r'https://cash.app/$jordank/12.50',
    );
    expect(const PayLinks(zelle: 'x').cashAppPayLink(100), isNull);
  });
}
