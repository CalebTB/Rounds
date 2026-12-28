import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The hold row's seventh spot, for any emoji (limits-1, Builds 3): a
/// `tap-min` target holding an `icon-button` circle.
///
/// Closed (V2ReactMore) the circle is `fill`, with a face and a plus in
/// `text`; a tap opens the phone's emoji keyboard or picker ([onTap]).
/// [open] (V2EmojiPick) it is a slot waiting for an emoji: a `text` ring
/// with a caret in it, and taps do nothing. One fades into the other in
/// `durationFast` (Motion 74, "the slot opens").
class ChatEmojiSpot extends StatefulWidget {
  const ChatEmojiSpot({
    super.key,
    required this.open,
    required this.label,
    required this.openLabel,
    required this.onTap,
  });

  final bool open;

  /// What a screen reader hears closed, and open.
  final String label;
  final String openLabel;

  /// Null while offline: the row is dimmed and does nothing.
  final VoidCallback? onTap;

  @override
  State<ChatEmojiSpot> createState() => _ChatEmojiSpotState();
}

class _ChatEmojiSpotState extends State<ChatEmojiSpot> {
  /// Keeps the fade's own state while what wraps it changes: closed it is
  /// a button, open only a label, and without this each change would
  /// start the circle afresh, with nothing to fade from.
  final _circle = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final open = widget.open;
    final spot = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSizes.tapMin,
        minHeight: AppSizes.tapMin,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox(
          width: AppSizes.iconButton,
          height: AppSizes.iconButton,
          child: KeptSwitcher(
            key: _circle,
            duration: AppDurations.durationFast,
            switchInCurve: AppEasing.easeSettle,
            switchOutCurve: AppEasing.easeSettle,
            child: open
                ? DecoratedBox(
                    key: const ValueKey('slot'),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.text, width: Hairlines.ring),
                    ),
                    child: Center(
                      child: SizedBox(
                        width: Hairlines.caret,
                        height: ChatReactionAmounts.slotCaret,
                        child: ColoredBox(color: c.text),
                      ),
                    ),
                  )
                : DecoratedBox(
                    key: const ValueKey('plus'),
                    decoration: BoxDecoration(
                      color: c.fill,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: CustomPaint(
                        size: const Size.square(ChatReactionAmounts.moreIcon),
                        painter: _FacePlusPainter(c.text),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
    if (open) {
      return Semantics(container: true, label: widget.openLabel, child: spot);
    }
    return Pressable(
      onTap: widget.onTap,
      semanticLabel: widget.label,
      child: spot,
    );
  }
}

/// V2ReactMore's icon in its 24-unit box: a face, smiling, with a plus at
/// its top corner, in lines with round ends.
class _FacePlusPainter extends CustomPainter {
  _FacePlusPainter(this.color);

  final Color color;

  static const double _box = 24;

  static final Path _lines = Path()
    ..addOval(Rect.fromCircle(center: const Offset(11, 13), radius: 7.5))
    // The smile.
    ..moveTo(8, 14.5)
    ..cubicTo(9, 17, 13, 17, 14, 14.5)
    // The eyes.
    ..moveTo(8.7, 10.8)
    ..lineTo(8.7, 10.9)
    ..moveTo(13.3, 10.8)
    ..lineTo(13.3, 10.9)
    // The plus.
    ..moveTo(19.5, 2.5)
    ..lineTo(19.5, 8.5)
    ..moveTo(16.5, 5.5)
    ..lineTo(22.5, 5.5);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _box, size.height / _box)
      ..drawPath(
        _lines,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = ChatReactionAmounts.moreIconStroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FacePlusPainter old) => old.color != color;
}
