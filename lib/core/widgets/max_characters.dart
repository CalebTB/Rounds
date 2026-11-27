import 'package:material_ui/material_ui.dart';

/// Keeps [child] at most [characters] wide in [style], at the phone's
/// current text size: the boards' CSS `max-width: 30ch`.
///
/// CSS measures `ch` as the width of the "0" glyph, so this lays out that
/// many of them. It narrows the line; it never widens it past the room the
/// parent gives.
class MaxCharacters extends StatelessWidget {
  const MaxCharacters({
    super.key,
    required this.characters,
    required this.style,
    required this.child,
  });

  final int characters;
  final TextStyle style;
  final Widget child;

  /// The glyph CSS measures a `ch` with. A measuring stick, never shown.
  static const String _ch = '0';

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        text: _ch * characters,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    );
  }
}
