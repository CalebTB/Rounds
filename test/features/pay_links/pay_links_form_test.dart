// The pay links as typed, as the server keeps them, and the ask store.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/pay_links/pay_links_form.dart';
import 'package:rounds/features/pay_links/prefs_pay_links_ask_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

TextEditingValue typed(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

String afterKey(String mark, String before, String after) =>
    handleFormatter(mark).formatEditUpdate(typed(before), typed(after)).text;

void main() {
  test('links are trimmed, with the @ and \$ off, and empty is none', () {
    final form = PayLinksForm();
    addTearDown(form.dispose);
    expect(form.isEmpty, isTrue);
    form.venmo.text = ' @sam-k ';
    form.cashApp.text = r'$samk';
    form.zelle.text = '  ';
    expect(form.links, const PayLinks(venmo: 'sam-k', cashApp: 'samk'));
    expect(form.isEmpty, isFalse);
  });

  test('a handle takes letters, digits, - and _, after one leading mark', () {
    expect(afterKey('@', '', '@'), '@');
    expect(afterKey('@', '@sam', '@sam_k-1'), '@sam_k-1');
    expect(afterKey('@', '@sam', '@sam!'), '@sam');
    expect(afterKey('@', '@sam', '@@sam'), '@sam');
    expect(afterKey(r'$', 'sam', r'sam$'), 'sam');
    expect(afterKey(r'$', '', r'$sam'), r'$sam');
  });

  test('the phone remembers it asked, one person at a time', () async {
    SharedPreferences.setMockInitialValues({});
    const store = PrefsPayLinksAskStore();
    expect(await store.asked('sam'), isFalse);
    await store.markAsked('sam');
    expect(await store.asked('sam'), isTrue);
    expect(await store.asked('jordan'), isFalse);
  });
}
