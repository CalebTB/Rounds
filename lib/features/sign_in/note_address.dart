import 'package:material_ui/material_ui.dart';

/// A sign-in note that names an address (MvpCode, MvpCodeExpired), as the
/// words go on its lines: the [note] in its own style, with the [address]
/// in [addressStyle].
///
/// The address keeps whole whenever it fits on a line by itself, with the
/// words stuck to it, such as the "." that ends the sentence: it moves to
/// the next line whole rather than break after its "@" or a ".". Only when
/// it is wider than the whole line may it break, after its "@" and each
/// "."; a piece still wider than the line is left to the paragraph's
/// `WidestWordFits` to shrink.
class NoteAddress {
  const NoteAddress({
    required this.note,
    required this.address,
    required this.addressStyle,
  });

  final String note;
  final String address;
  final TextStyle addressStyle;

  /// The note's span for a line [room] wide, measured in [style] (the
  /// paragraph's, with what it inherits) at [scaler], as it is drawn.
  TextSpan span({
    required double room,
    required TextStyle style,
    required TextScaler scaler,
    required TextDirection direction,
    Locale? locale,
  }) {
    final at = note.indexOf(address);
    if (at < 0) return TextSpan(text: note);
    final before = note.substring(0, at);
    final after = note.substring(at + address.length);
    final whole = _fits(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: _stuckBefore.stringMatch(before)),
          TextSpan(text: address, style: addressStyle),
          TextSpan(text: _stuckAfter.stringMatch(after)),
        ],
      ),
      room: room,
      scaler: scaler,
      direction: direction,
      locale: locale,
    );
    return TextSpan(
      children: [
        TextSpan(text: before),
        TextSpan(
          text: whole ? kept(address) : wrappable(address),
          style: addressStyle,
        ),
        TextSpan(text: after),
      ],
    );
  }

  static bool _fits(
    TextSpan run, {
    required double room,
    required TextScaler scaler,
    required TextDirection direction,
    Locale? locale,
  }) {
    final painter = TextPainter(
      text: run,
      textScaler: scaler,
      textDirection: direction,
      locale: locale,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width <= room;
  }

  /// [address] with nowhere to break: a word joiner, never seen or read,
  /// beside each character that could otherwise give the line a place to
  /// break, such as a "-" or a "+". Letters, digits, "@" and "." never do
  /// among themselves.
  static String kept(String address) {
    final out = StringBuffer();
    final chars = address.runes.map(String.fromCharCode).toList();
    for (var i = 0; i < chars.length; i++) {
      if (i > 0 &&
          !(_joined.hasMatch(chars[i - 1]) && _joined.hasMatch(chars[i]))) {
        out.write(_wordJoiner);
      }
      out.write(chars[i]);
    }
    return out.toString();
  }

  /// [address] with a place it may break after its "@" and each ".": a
  /// zero width space, which is never seen or read.
  static String wrappable(String address) =>
      address.replaceAllMapped(_wrapsAfter, (match) => '${match[0]}​');

  static const _wordJoiner = '⁠';
  static final _joined = RegExp(r'[A-Za-z0-9@.]');
  static final _wrapsAfter = RegExp('[@.]');
  static final _stuckBefore = RegExp(r'\S*$');
  static final _stuckAfter = RegExp(r'^\S*');
}
