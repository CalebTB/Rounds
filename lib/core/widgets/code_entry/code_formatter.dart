import 'package:flutter/services.dart';

import '../../theme/theme.dart';

/// Shapes what reaches the code field into at most six digits, with the
/// caret after the last (Motion 4 · Code entry).
///
/// - Anything but a digit is dropped, so a pasted "482 913" or a code
///   offered by the keyboard with its words around it fills all six.
/// - A paste over digits already there takes the pasted code, not the
///   first six of both.
/// - While [locked] says so, as while the code is checked, nothing
///   changes.
/// - While [startsOver] says so, as just after a wrong code, the next key
///   starts again from the first box and a delete clears all six, as the
///   board's `press` and `del` do.
///
/// The phone's keyboard keeps its own copy of the text and builds each key
/// on it. When this formatter gives back other text than the keyboard sent
/// (a start over, a key while locked, a cut to six), the keyboard is told,
/// but keys typed a few milliseconds apart can still build on its old copy.
/// Those are read as the keys they are, laid on the field's own digits, so
/// none is lost and no old digit comes back.
class CodeFormatter extends TextInputFormatter {
  CodeFormatter({required this.locked, required this.startsOver});

  final bool Function() locked;
  final bool Function() startsOver;

  static const _length = ComponentAmounts.codeDigits;
  static final _notDigit = RegExp(r'\D');

  /// The keyboard's copy, while it differs from the field's text: what it
  /// last sent, which this formatter answered with something else.
  String? _theirs;

  /// The text this formatter last gave back, to tell when the field was
  /// changed some other way, as when the screen clears it.
  String? _given;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Changed by the screen: the keyboard is sent the new text at once.
    if (_given != null && oldValue.text != _given) _theirs = null;
    final shaped = _shape(oldValue, newValue.text);
    _given = shaped.text;
    _theirs = shaped.text == newValue.text ? null : newValue.text;
    return shaped;
  }

  /// Forgets the keyboard's old copy: the field has just been given to a
  /// new keyboard connection, which starts from the field's own text.
  void resync() {
    _theirs = null;
    _given = null;
  }

  TextEditingValue _shape(TextEditingValue oldValue, String now) {
    if (locked()) return oldValue;
    final was = oldValue.text;
    final keys = _keysOnTheirs(now);
    final String code;
    if (keys != null) {
      if (keys.added.isEmpty && !keys.deleted) return oldValue;
      code = _laid(was, keys);
    } else if (startsOver()) {
      code = _startedOver(oldValue, now);
    } else {
      final added = _digits(
        now.startsWith(was) ? now.substring(was.length) : now,
      );
      final all = _digits(now);
      code = all.length > _length && added.length >= _length ? added : all;
    }
    final kept = code.length > _length ? code.substring(0, _length) : code;
    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(offset: kept.length),
    );
  }

  /// The keys in [now] when the keyboard built it on its old copy: digits
  /// added at its end, or one delete. Null when it built on the field's
  /// own text.
  ({String added, bool deleted})? _keysOnTheirs(String now) {
    final theirs = _theirs;
    if (theirs == null) return null;
    if (now.startsWith(theirs)) {
      return (added: _digits(now.substring(theirs.length)), deleted: false);
    }
    if (now.length == theirs.length - 1 && theirs.startsWith(now)) {
      return (added: '', deleted: true);
    }
    return null;
  }

  /// [keys] laid on the field's digits [was].
  String _laid(String was, ({String added, bool deleted}) keys) {
    if (startsOver()) return keys.deleted ? '' : keys.added;
    if (keys.deleted) {
      return was.isEmpty ? '' : was.substring(0, was.length - 1);
    }
    return keys.added.length >= _length ? keys.added : was + keys.added;
  }

  /// The first key after a wrong code: its digits alone, or nothing for a
  /// delete. The wrong code is selected whole (`AppCodeEntry`), so the
  /// keyboard puts the key in its place; a keyboard that hasn't yet heard
  /// of the selection adds the key after it instead.
  String _startedOver(TextEditingValue oldValue, String now) {
    final was = oldValue.text;
    if (now.startsWith(was)) return _digits(now.substring(was.length));
    // A delete at the caret, on a keyboard that hasn't heard of the
    // selection. A key in the selection's place leaves one digit instead.
    if (now.length == was.length - 1 && was.startsWith(now)) return '';
    final selection = oldValue.selection;
    if (selection.isValid && !selection.isCollapsed) {
      final before = was.substring(0, selection.start);
      final after = was.substring(selection.end);
      if (now.length >= before.length + after.length &&
          now.startsWith(before) &&
          now.endsWith(after)) {
        return _digits(now.substring(before.length, now.length - after.length));
      }
    }
    if (was.startsWith(now)) return '';
    return _digits(now);
  }

  static String _digits(String text) => text.replaceAll(_notDigit, '');
}
