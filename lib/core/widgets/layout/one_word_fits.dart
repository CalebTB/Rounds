import 'package:material_ui/material_ui.dart';

import 'widest_word_fits.dart';

/// Words that wrap as text does; but a single word wider than its room, as
/// "Friendsgiving" is at the largest text on a phone, shrinks to fit on
/// its line rather than break inside itself, as a one-word title in the top
/// bar does (Sprint 1, decision 28). Words that wrap do the same for their
/// widest word: when it is wider than the line, as "Alexandria" in
/// `title-1` is at the largest text on a small phone, the words shrink
/// together until it fits (`WidestWordFits`). [maxLines] and [overflow]
/// apply to words that wrap.
class OneWordFits extends StatelessWidget {
  const OneWordFits(
    this.text, {
    super.key,
    required this.style,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Whether [text] is one word, with no space inside it.
  static bool isOneWord(String text) => !text.trim().contains(_space);

  static final _space = RegExp(r'\s');

  @override
  Widget build(BuildContext context) {
    if (!isOneWord(text)) {
      return WidestWordFits(
        child: Text(text, maxLines: maxLines, overflow: overflow, style: style),
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, maxLines: 1, softWrap: false, style: style),
    );
  }
}
