import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import 'chat_reaction.dart';

/// A reaction, drawn in its square box of [size]:
/// `ChatReactionAmounts.holdArt` in the hold row, `whoArt` in Who reacted,
/// `badgeArt` on a badge. It is decoration: what holds it says its name.
///
/// One of Rounds' six is drawn in code (V2ReactionPack): a filled shape in
/// the theme's `mint`, `member-coral`, `peach`, `sunny`, `berry` or `sky`,
/// outlined in `on-sunny`, so it follows light and dark and looks the same
/// on iPhone and Android. Never emoji text. No fill is one a group's theme
/// changes: Love's heart is `member-coral`, the original coral, not the
/// brand's `coral` (themes-1, Part A).
///
/// An emoji (limits-1, V2EmojiReacted) is the phone's own picture of it,
/// in the same box (`ChatEmojiArt`).
class ChatReactionArt extends StatelessWidget {
  const ChatReactionArt(this.reaction, {super.key, required this.size});

  final ChatReaction reaction;
  final double size;

  @override
  Widget build(BuildContext context) => switch (reaction) {
    final RoundsReaction six => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ReactionPainter(six, _ArtColors.of(context.colors)),
      ),
    ),
    EmojiReaction(:final emoji) => ChatEmojiArt(emoji, size: size),
  };
}

/// One emoji in a square box of [size], as the phone's own font draws it
/// (V2EmojiReacted, V2EmojiYours, V2EmojiWho): its picture
/// `emojiGlyphShare` of the box, the same at every text size, as Rounds'
/// own art is. One the phone's font can only draw as several pictures
/// side by side shrinks to fit.
///
/// Like Rounds' own art it says nothing to a screen reader by itself:
/// whatever draws it names it (`chatReactionName`).
class ChatEmojiArt extends StatelessWidget {
  const ChatEmojiArt(this.emoji, {super.key, required this.size});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: ExcludeSemantics(
        child: Text(
          emoji,
          maxLines: 1,
          softWrap: false,
          textScaler: TextScaler.noScaling,
          style: AppTextStyles.body.copyWith(
            color: context.colors.text,
            fontSize: size * ChatReactionAmounts.emojiGlyphShare,
            height: ChatReactionAmounts.emojiLine,
          ),
        ),
      ),
    ),
  );
}

/// The colours one drawing takes from the theme.
@immutable
class _ArtColors {
  const _ArtColors({
    required this.mint,
    required this.memberCoral,
    required this.peach,
    required this.sunny,
    required this.berry,
    required this.sky,
    required this.outline,
    required this.light,
  });

  factory _ArtColors.of(AppColors c) => _ArtColors(
    mint: c.mint,
    memberCoral: c.memberCoral,
    peach: c.peach,
    sunny: c.sunny,
    berry: c.berry,
    sky: c.sky,
    outline: c.onSunny,
    light: c.onPlum,
  );

  final Color mint;
  final Color memberCoral;
  final Color peach;
  final Color sunny;
  final Color berry;
  final Color sky;

  /// `on-sunny`: every reaction's outline, and Ha ha's and Question's
  /// marks.
  final Color outline;

  /// `on-plum`: Love's shine and Wow's marks.
  final Color light;

  @override
  bool operator ==(Object other) =>
      other is _ArtColors &&
      other.mint == mint &&
      other.memberCoral == memberCoral &&
      other.peach == peach &&
      other.sunny == sunny &&
      other.berry == berry &&
      other.sky == sky &&
      other.outline == outline &&
      other.light == light;

  @override
  int get hashCode =>
      Object.hash(mint, memberCoral, peach, sunny, berry, sky, outline, light);
}

/// V2ReactionPack's drawings, in their 24-unit box.
class _ReactionPainter extends CustomPainter {
  _ReactionPainter(this.reaction, this.colors);

  final RoundsReaction reaction;
  final _ArtColors colors;

  // V2ReactionPack's geometry: a 24 box, outlines 1.6 wide, Question's
  // hook 2 and Wow's marks 2.2.
  static const double _box = 24;
  static const double _middle = 12;
  static const double _outline = 1.6;
  static const double _hook = 2;
  static const double _bar = 2.2;

  /// Love's shine and Question's hook are arcs of this radius.
  static const double _arcRadius = 2.4;
  static const Radius _arc = Radius.circular(_arcRadius);

  /// Like's thumb; Dislike is the same, turned over.
  static final Path _thumb = Path()
    ..addRect(const Rect.fromLTRB(3.5, 10.5, 7.5, 20.5))
    ..moveTo(7.5, 10.5)
    ..lineTo(11, 3.5)
    ..cubicTo(12.6, 3.5, 13.6, 4.7, 13.2, 6.3)
    ..lineTo(12.5, 9.5)
    ..lineTo(18.5, 9.5)
    ..cubicTo(19.8, 9.5, 20.7, 10.7, 20.4, 11.9)
    ..lineTo(18.9, 18.6)
    ..cubicTo(18.7, 19.7, 17.8, 20.5, 16.7, 20.5)
    ..lineTo(7.5, 20.5)
    ..close();

  static final Path _heart = Path()
    ..moveTo(12, 20)
    ..cubicTo(12, 20, 3.5, 14.6, 3.5, 8.8)
    ..cubicTo(3.5, 6.1, 5.6, 4, 8.2, 4)
    ..cubicTo(9.8, 4, 11.2, 4.8, 12, 6)
    ..cubicTo(12.8, 4.8, 14.2, 4, 15.8, 4)
    ..cubicTo(18.4, 4, 20.5, 6.1, 20.5, 8.8)
    ..cubicTo(20.5, 14.6, 12, 20, 12, 20)
    ..close();

  static final Path _shine = Path()
    ..moveTo(6.6, 8.6)
    ..arcToPoint(const Offset(8.6, 6.4), radius: _arc);

  static final Path _eyes = Path()
    ..moveTo(7.4, 10.2)
    ..quadraticBezierTo(8.9, 8.4, 10.4, 10.2)
    ..moveTo(13.6, 10.2)
    ..quadraticBezierTo(15.1, 8.4, 16.6, 10.2);

  static final Path _laugh = Path()
    ..moveTo(7.4, 13)
    ..lineTo(16.6, 13)
    ..cubicTo(16.1, 16.4, 14.3, 18, 12, 18)
    ..cubicTo(9.7, 18, 7.9, 16.4, 7.4, 13)
    ..close();

  static final Path _burst = Path()
    ..addPolygon(const [
      Offset(12, 2),
      Offset(14.8, 5.3),
      Offset(19.1, 4.9),
      Offset(18.7, 9.2),
      Offset(22, 12),
      Offset(18.7, 14.8),
      Offset(19.1, 19.1),
      Offset(14.8, 18.7),
      Offset(12, 22),
      Offset(9.2, 18.7),
      Offset(4.9, 19.1),
      Offset(5.3, 14.8),
      Offset(2, 12),
      Offset(5.3, 9.2),
      Offset(4.9, 4.9),
      Offset(9.2, 5.3),
    ], true);

  static final Path _bars = Path()
    ..moveTo(10.2, 8)
    ..lineTo(10.2, 12.4)
    ..moveTo(13.8, 8)
    ..lineTo(13.8, 12.4);

  static final Path _speech = Path()
    ..moveTo(12, 3.5)
    ..cubicTo(16.7, 3.5, 20.5, 7.1, 20.5, 11.5)
    ..cubicTo(20.5, 15.9, 16.7, 19.5, 12, 19.5)
    ..cubicTo(10.6, 19.5, 9.3, 19.2, 8.1, 18.6)
    ..lineTo(4, 20.3)
    ..lineTo(5.3, 16.4)
    ..cubicTo(4.2, 15, 3.5, 13.3, 3.5, 11.5)
    ..cubicTo(3.5, 7.1, 7.3, 3.5, 12, 3.5)
    ..close();

  static final Path _questionHook = Path()
    ..moveTo(9.7, 9.4)
    ..arcToPoint(const Offset(13.1, 11.6), radius: _arc, largeArc: true)
    ..cubicTo(12.4, 12, 12, 12.5, 12, 13.4);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _box, size.height / _box);
    switch (reaction) {
      case RoundsReaction.like:
        _shape(canvas, _thumb, colors.mint);
      case RoundsReaction.dislike:
        canvas
          ..save()
          ..translate(_middle, _middle)
          ..rotate(math.pi)
          ..translate(-_middle, -_middle);
        _shape(canvas, _thumb, colors.peach);
        canvas.restore();
      case RoundsReaction.love:
        _shape(canvas, _heart, colors.memberCoral);
        _line(canvas, _shine, colors.light, _outline);
      case RoundsReaction.haha:
        _shape(
          canvas,
          Path()..addOval(
            Rect.fromCircle(center: const Offset(_middle, _middle), radius: 9),
          ),
          colors.sunny,
        );
        _line(canvas, _eyes, colors.outline, _outline);
        canvas.drawPath(_laugh, Paint()..color = colors.outline);
      case RoundsReaction.wow:
        _shape(canvas, _burst, colors.berry);
        _line(canvas, _bars, colors.light, _bar);
        final dot = Paint()..color = colors.light;
        canvas
          ..drawCircle(const Offset(10.2, 15.4), 1.2, dot)
          ..drawCircle(const Offset(13.8, 15.4), 1.2, dot);
      case RoundsReaction.question:
        _shape(canvas, _speech, colors.sky);
        _line(canvas, _questionHook, colors.outline, _hook);
        canvas.drawCircle(
          const Offset(_middle, 16.2),
          1.15,
          Paint()..color = colors.outline,
        );
    }
    canvas.restore();
  }

  /// [path] filled with [fill] and outlined in `on-sunny`.
  void _shape(Canvas canvas, Path path, Color fill) {
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = colors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = _outline
          ..strokeJoin = StrokeJoin.round,
      );
  }

  /// [path] as a line of [width] in [color], with round ends.
  void _line(Canvas canvas, Path path, Color color, double width) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ReactionPainter old) =>
      old.reaction != reaction || old.colors != colors;
}
