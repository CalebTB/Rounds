import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's own keyboard, as iPhone and Android run it: it keeps its own
/// copy of the focused field's text, builds each key on that copy, and
/// sends the field the result.
///
/// The app's answers (`TextInput.setEditingState`, sent when the app
/// changes the text itself) reach the copy only when the test says
/// ([hearAll]). On a phone they cross between threads, so keys typed a few
/// milliseconds apart, as by a fast typist, an autofill or the simulator,
/// can build on a copy the app has already changed. [tester.enterText]
/// can't show that: it always builds on the app's own text.
///
/// Keys go with no pump. Pump between them, or not, as the test needs.
class PhoneKeyboard {
  /// A keyboard that has heard everything the app has sent so far: its
  /// copy is [holding], the field's value now.
  PhoneKeyboard(this.tester, {required TextEditingValue holding})
    : _heard = _answers(tester).length {
    _take(holding);
  }

  final WidgetTester tester;

  /// The keyboard's copy of the text, and where its caret or selection is.
  String text = '';
  TextSelection selection = const TextSelection.collapsed(offset: 0);

  int _heard;

  static List<TextEditingValue> _answers(WidgetTester tester) => [
    for (final call in tester.testTextInput.log)
      if (call.method == 'TextInput.setEditingState')
        TextEditingValue.fromJSON(call.arguments as Map<String, dynamic>),
  ];

  /// How many answers the app has sent that this keyboard hasn't heard.
  int get unheard => _answers(tester).length - _heard;

  /// Takes the app's latest answer, as the phone does once it arrives.
  void hearAll() {
    final answers = _answers(tester);
    if (answers.length > _heard) _take(answers.last);
    _heard = answers.length;
  }

  /// Takes every answer but the newest, as a phone a key behind does.
  void hearAllButNewest() {
    final answers = _answers(tester);
    if (answers.length - 1 > _heard) _take(answers[answers.length - 2]);
    if (answers.length - 1 > _heard) _heard = answers.length - 1;
  }

  void _take(TextEditingValue value) {
    text = value.text;
    selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: text.length);
  }

  /// Types each character of [keys] in turn, each sent on its own.
  void type(String keys) {
    for (final key in keys.split('')) {
      _replaceSelection(key);
    }
  }

  /// Presses delete [times] times: the selection goes, or else the
  /// character before the caret.
  void delete([int times = 1]) {
    for (var i = 0; i < times; i++) {
      if (selection.isCollapsed && selection.start > 0) {
        selection = TextSelection(
          baseOffset: selection.start - 1,
          extentOffset: selection.start,
        );
      }
      _replaceSelection('');
    }
  }

  /// Fills the field at once, as the phone's one-time-code autofill does.
  void autofill(String code) => _replaceSelection(code);

  void _replaceSelection(String with_) {
    final start = selection.start.clamp(0, text.length);
    final end = selection.end.clamp(0, text.length);
    text = text.replaceRange(start, end, with_);
    selection = TextSelection.collapsed(offset: start + with_.length);
    tester.testTextInput.updateEditingValue(
      TextEditingValue(text: text, selection: selection),
    );
  }
}
