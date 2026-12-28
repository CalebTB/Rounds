// What yearly saves over monthly (plus-1, Decided 14): worked out from
// Apple's two prices, rounded down, and nothing where it saves nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/plus/buy/buy_state.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/store/plus_product.dart';

void main() {
  BuyState sold({double? year, double? month}) => BuyState(
    phase: BuyPhase.selling,
    products: (
      yearly: year == null
          ? null
          : PlusProduct(id: 'y', price: '$year', amount: year),
      monthly: month == null
          ? null
          : PlusProduct(id: 'm', price: '$month', amount: month),
    ),
  );

  test('yearly saves 30% at the two real prices', () {
    expect(sold(year: 24.99, month: 2.99).saves, 30);
  });

  test('it rounds down, never up', () {
    expect(sold(year: 20, month: 2.5).saves, 33);
    expect(sold(year: 23.9, month: 2).saves, null);
  });

  test('it says nothing where yearly saves nothing, or one is missing', () {
    expect(sold(year: 24, month: 2).saves, null);
    expect(sold(year: 30, month: 2).saves, null);
    expect(sold(year: 24.99).saves, null);
    expect(sold(month: 2.99).saves, null);
    expect(sold(year: 24.99, month: 0).saves, null);
  });

  test('a line lasts until the next change', () {
    final failed = sold(year: 24.99).change(line: BuyLine.failed);
    expect(failed.line, BuyLine.failed);
    expect(failed.change(plan: PassPlan.monthly).line, null);
  });
}
