import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import 'chat_arrival.dart';
import 'chat_friend_message.dart';
import 'chat_line_words.dart';
import 'chat_marks.dart';
import 'chat_own_message.dart';
import 'chat_rows.dart';
import 'chat_scroll_controller.dart';
import 'chat_words.dart';

/// Who a message is from, as the thread shows them: a name and a face's
/// colour.
typedef ChatSender = ({String name, AvatarColor color});

/// The thread (MvpChat): its rows oldest at the top, `space-3` apart, a
/// run's messages `space-1` apart, in the screen's `space-4` margins. It
/// opens on the newest at the bottom, a short thread sitting at the
/// bottom too.
///
/// A row that wasn't there when it opened rises in (Motion 21,
/// `ChatArrival`): growing its room while the newest is in view, so the
/// thread slides up; otherwise taking its room at once while the view
/// keeps its place.
class ChatThreadView extends StatefulWidget {
  const ChatThreadView({
    super.key,
    required this.rows,
    required this.scroll,
    required this.senderOf,
    required this.viewerId,
    required this.zone,
    required this.today,
    required this.empty,
    required this.wrap,
    required this.onRetry,
  });

  final List<ChatRow> rows;
  final ChatScrollController scroll;
  final ChatSender Function(String authorId) senderOf;
  final String? viewerId;
  final PhoneTimeZone zone;
  final CalendarDay today;

  /// What shows while there are no rows (MvpChatEmpty). The thread stays
  /// in place behind it, so the first message rises in.
  final Widget empty;

  /// Puts a sent message's bubble in its menu.
  final Widget Function(ChatTextRow row, Widget bubble) wrap;

  /// Sends a failed message again.
  final void Function(ChatTextRow row) onRetry;

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  /// Every row's key seen so far, and the ones that came in later, each
  /// with whether its room grows.
  final _seen = <String>{};
  final _arrived = <String, bool>{};

  @override
  void initState() {
    super.initState();
    _seen.addAll([for (final row in widget.rows) row.key]);
  }

  @override
  void didUpdateWidget(ChatThreadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final fresh = [
      for (final row in widget.rows)
        if (!_seen.contains(row.key)) row.key,
    ];
    if (fresh.isEmpty) return;
    final atNewest = widget.scroll.atNewest;
    if (!atNewest) widget.scroll.keepPlace();
    for (final key in fresh) {
      _arrived[key] = atNewest;
    }
    _seen.addAll(fresh);
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) return widget.empty;
    return SingleChildScrollView(
      controller: widget.scroll,
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
      child: ContentMargins(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++)
              ChatArrival(
                key: ValueKey(rows[i].key),
                arrives: _arrived.containsKey(rows[i].key),
                grows: _arrived[rows[i].key] ?? false,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: i == 0 ? 0 : _gapAbove(rows[i - 1], rows[i]),
                  ),
                  child: _row(context, rows[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// `space-1` inside a run, `space-3` between everything else.
  static double _gapAbove(ChatRow before, ChatRow row) =>
      row is ChatTextRow && !row.startsRun
      ? AppSpacing.space1
      : AppSpacing.space3;

  Widget _row(BuildContext context, ChatRow row) {
    final words = AppLocalizations.of(context);
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    return switch (row) {
      ChatDayRow(:final day) => ChatDayMark(
        day: words.chatDay(day, today: widget.today),
      ),
      ChatNewRow() => const ChatNewMark(),
      ChatLineRow(:final message) => ChatLineMark(
        words: words.chatLineText(
          message.line!,
          widget.zone,
          viewerId: widget.viewerId,
          twentyFourHour: twentyFourHour,
        ),
      ),
      final ChatTextRow text => _text(text, words, twentyFourHour),
    };
  }

  Widget _text(ChatTextRow row, AppLocalizations words, bool twentyFourHour) {
    final time = words.eventClockTime(
      widget.zone.wallClock(row.at),
      twentyFourHour: twentyFourHour,
    );
    Widget wrap(Widget bubble) => widget.wrap(row, bubble);
    if (row.own) {
      return ChatOwnMessage(
        row: row,
        time: time,
        wrap: wrap,
        onRetry: () => widget.onRetry(row),
      );
    }
    final sender = widget.senderOf(row.authorId);
    return ChatFriendMessage(
      row: row,
      name: sender.name,
      color: sender.color,
      time: time,
      wrap: wrap,
    );
  }
}
