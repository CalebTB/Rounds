import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'nudge_voice.dart';

/// A sample nudge's sentence, which changes with the voice and never
/// changes size (Motion 69): every voice's words are laid out in the same
/// place and only [shown]'s are seen, so there is always room for the
/// longest, and for the board's two lines.
///
/// When [shown] changes, [changeAfter] later the old words fade out and
/// the new ones in, over `durationFast`. With Reduce Motion on they don't
/// wait. A word wider than its line shrinks them all rather than break
/// (`WidestWordFits`).
class ChangingSentence extends StatefulWidget {
  const ChangingSentence({
    super.key,
    required this.sentences,
    required this.shown,
    required this.changeAfter,
  });

  final Map<NudgeVoice, String> sentences;
  final NudgeVoice shown;
  final Duration changeAfter;

  @override
  State<ChangingSentence> createState() => _ChangingSentenceState();
}

class _ChangingSentenceState extends State<ChangingSentence> {
  /// The board gives every sample room for two lines, also where all its
  /// words fit on one.
  static const _boardLines = 2;

  /// Whose words show now: [ChangingSentence.shown], once its wait is over.
  late NudgeVoice _shown = widget.shown;
  Timer? _wait;

  @override
  void didUpdateWidget(ChangingSentence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown == oldWidget.shown) return;
    _wait?.cancel();
    if (widget.changeAfter == Duration.zero || ReduceMotion.isOn(context)) {
      _shown = widget.shown;
      return;
    }
    _wait = Timer(widget.changeAfter, () {
      if (mounted) setState(() => _shown = widget.shown);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.callout.copyWith(color: context.colors.text);
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return WidestWordFits(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: line * _boardLines),
        child: Stack(
          children: [
            for (final MapEntry(key: voice, value: words)
                in widget.sentences.entries)
              KeptTween<double>(
                tween: Tween(end: voice == _shown ? 1 : 0),
                duration: AppDurations.durationFast,
                curve: AppEasing.easeSettle,
                builder: (context, opacity, child) => IgnorePointer(
                  ignoring: voice != _shown,
                  child: Opacity(opacity: opacity.clamp(0, 1), child: child),
                ),
                child: Text(words, style: style),
              ),
          ],
        ),
      ),
    );
  }
}
