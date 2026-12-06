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
/// Rows are built only as they come into view, so a long thread opens as
/// fast as a short one. About a screen before the oldest row shows, it
/// asks for the page before it ([onNearOldest]); those rows come in above,
/// where the reader isn't, and nothing that shows moves.
///
/// A row that wasn't there when it opened rises in (Motion 21,
/// `ChatArrival`): growing its room while the newest is in view, so the
/// thread slides up; otherwise taking its room at once below the view,
/// which keeps its place. The thread is two lists back to back for that:
/// the rows above the anchor, and under it the ones that came while the
/// reader was further up (`ChatScrollController`). Back at the newest, the
/// next row in makes them one list again.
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
    required this.onNearOldest,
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

  /// The reader is about a screen from the oldest row: read the page
  /// before it, if there is one. Called as often as that holds.
  final VoidCallback onNearOldest;

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  /// Every row's key seen so far, and the ones that came in later, each
  /// with whether its room grows.
  final _seen = <String>{};
  final _arrived = <String, bool>{};

  /// The rows that came in while the reader was further up: the list
  /// under the anchor.
  final _below = <String>{};
  final _anchor = UniqueKey();

  @override
  void initState() {
    super.initState();
    _seen.addAll([for (final row in widget.rows) row.key]);
  }

  @override
  void didUpdateWidget(ChatThreadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final rows = widget.rows;
    // Rows above the first message already seen are an older page.
    final firstSeen = rows.indexWhere(
      (row) =>
          row is! ChatDayRow && row is! ChatNewRow && _seen.contains(row.key),
    );
    if (firstSeen < 0 && _seen.isNotEmpty) {
      _seen.addAll([for (final row in rows) row.key]);
      return;
    }
    final fresh = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final key = rows[i].key;
      if (_seen.contains(key)) continue;
      if (i < firstSeen) {
        _seen.add(key);
      } else {
        fresh.add(key);
      }
    }
    if (fresh.isEmpty) return;
    final atNewest = widget.scroll.atNewest;
    // Resting at the newest, the two lists become one again.
    if (widget.scroll.restsAtNewest) {
      _below.clear();
    } else {
      _below.addAll(fresh);
    }
    for (final key in fresh) {
      _arrived[key] = atNewest;
    }
    _seen.addAll(fresh);
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) return widget.empty;
    var split = rows.length;
    while (split > 0 && _below.contains(rows[split - 1].key)) {
      split--;
    }
    final at = {for (var i = 0; i < rows.length; i++) rows[i].key: i};
    int? indexOf(Key key) => key is ValueKey<String> ? at[key.value] : null;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (note) => _nearOldest(note.metrics, note.depth),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (note) => _nearOldest(note.metrics, note.depth),
        child: CustomScrollView(
          controller: widget.scroll,
          reverse: true,
          center: _anchor,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            // Under the anchor, top to bottom.
            SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space2),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, j) => _item(context, split + j),
                  childCount: rows.length - split,
                  findChildIndexCallback: (key) {
                    final index = indexOf(key);
                    return index == null || index < split
                        ? null
                        : index - split;
                  },
                ),
              ),
            ),
            // Above it, bottom to top.
            SliverPadding(
              key: _anchor,
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _item(context, split - 1 - i),
                  childCount: split,
                  findChildIndexCallback: (key) {
                    final index = indexOf(key);
                    return index == null || index >= split
                        ? null
                        : split - 1 - index;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Asks for the older page when the reader is within a screen of the
  /// oldest row.
  bool _nearOldest(ScrollMetrics metrics, int depth) {
    if (depth == 0 && metrics.extentAfter < metrics.viewportDimension) {
      widget.onNearOldest();
    }
    return false;
  }

  /// The row at [index], oldest first, in its margins and gap.
  Widget _item(BuildContext context, int index) {
    final rows = widget.rows;
    final row = rows[index];
    return ChatArrival(
      key: ValueKey(row.key),
      arrives: _arrived.containsKey(row.key),
      grows: _arrived[row.key] ?? false,
      child: ContentMargins(
        child: Padding(
          padding: EdgeInsets.only(
            top: index == 0 ? 0 : _gapAbove(rows[index - 1], row),
          ),
          child: _row(context, row),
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
