// Settle up's line under Mark as paid follows the links the person gave
// (MvpSettle, MvpSettleZelle; Sprint 10): Venmo and Cash App open with the
// amount, Zelle only is copied and sent from the bank app, and with none
// they pay their own way.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/settle/settle_words.dart';

import '../../support/app_harness.dart' show strings;

void main() {
  const app = AppConfig.appName;

  test('Venmo and Cash App both open with the amount', () {
    expect(
      strings.settleCaption(
        const PayLinks(venmo: 'jordan', cashApp: 'jordan'),
        1800,
        'Jordan',
      ),
      strings.settleCaptionBoth(r'$18', 'Jordan', app),
    );
  });

  test('Zelle only says to send it from the bank app, not "your own way"', () {
    final line = strings.settleCaption(
      const PayLinks(zelle: 'jordan@example.com'),
      1800,
      'Jordan',
    );
    expect(line, strings.settleCaptionZelle(r'$18', 'Jordan', app));
    expect(line, contains('Zelle'));
    expect(line, contains(r'$18'));
    expect(line, isNot(strings.settleCaptionNone('Jordan', app)));
  });

  test('a link that opens comes first when Zelle is there too', () {
    expect(
      strings.settleCaption(
        const PayLinks(venmo: 'jordan', zelle: 'jordan@example.com'),
        1800,
        'Jordan',
      ),
      strings.settleCaptionOne(strings.settlePayVenmo, r'$18', 'Jordan', app),
    );
  });

  test('no links at all: pay your own way', () {
    expect(
      strings.settleCaption(const PayLinks.none(), 1800, 'Jordan'),
      strings.settleCaptionNone('Jordan', app),
    );
  });
}
