import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'chat_bubble.dart';
import 'chat_own_status.dart';
import 'chat_rows.dart';

/// Your own message on the right (MvpChat): the `plum` bubble, at most
/// `ComponentAmounts.chatBubbleMaxShare` of the row, and under the last of
/// a run, or under one still waiting, its line: the time, "Waiting to
/// send" or "Not sent. Tap to retry." That line swaps with a fade in
/// `durationFast` (Motion 21, "Waiting or Not sent swaps underneath").
///
/// [wrap] puts a sent bubble in the message's menu; a waiting one isn't.
/// A reply carries its [quote] in the bubble (V2ChatReply), and the
/// people it mentions show by name ([mentions], V2ChatMention). [swipe]
/// lets the bubble and its line be swiped to reply (Motion 40).
class ChatOwnMessage extends StatelessWidget {
  const ChatOwnMessage({
    super.key,
    required this.row,
    required this.time,
    required this.wrap,
    required this.onRetry,
    this.quote,
    this.mentions = const [],
    this.swipe = _asIs,
  });

  final ChatTextRow row;

  /// When it was sent, or typed while it waits, on this phone's clock.
  final String time;
  final Widget Function(Widget bubble) wrap;

  /// Sends a failed one again.
  final VoidCallback onRetry;
  final Widget? quote;

  /// The first names of the people it mentions.
  final List<String> mentions;
  final Widget Function(Widget message) swipe;

  static Widget _asIs(Widget message) => message;

  @override
  Widget build(BuildContext context) {
    final bubble = ChatBubble(
      body: row.body,
      own: true,
      tail: row.endsRun,
      quote: quote,
      mentions: mentions,
    );
    final showsLine = row.endsRun || row.waits;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    // The thread's margins centre a row that is narrower than the content
    // width, so the column is pinned to the end edge: yours sit on the right.
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: swipe(
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1 / 2,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      constraints.maxWidth *
                      ComponentAmounts.chatBubbleMaxShare,
                ),
                child: row.waits ? bubble : wrap(bubble),
              ),
              KeptSwitcher(
                duration: fade.duration,
                switchInCurve: fade.curve,
                switchOutCurve: fade.curve,
                layoutBuilder: (current, previous) => Stack(
                  alignment: AlignmentDirectional.topEnd,
                  children: [...previous, ?current],
                ),
                child: showsLine
                    ? ChatOwnStatusLine(
                        key: ValueKey((row.status, time)),
                        status: row.status,
                        time: time,
                        onRetry: onRetry,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
