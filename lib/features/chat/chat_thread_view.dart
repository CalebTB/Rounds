import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/config/app_config.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../birthday/day/birthday_today_mark.dart';
import '../chat_plan/card_landing.dart';
import '../chat_plan/made_card.dart';
import '../chat_plan/made_line_text.dart';
import '../chat_suggest/suggest_slot.dart';
import '../event/event_when_words.dart';
import 'chat_arrival.dart';
import 'chat_friend_message.dart';
import 'chat_held_rows.dart';
import 'chat_jump.dart';
import 'chat_line_words.dart';
import 'chat_marks.dart';
import 'chat_message.dart';
import 'chat_new_below_pill.dart';
import 'chat_own_message.dart';
import 'chat_quote.dart';
import 'chat_reply_quote.dart';
import 'chat_rows.dart';
import 'chat_scroll_controller.dart';
import 'chat_swipe_to_reply.dart';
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
/// next row in makes them one list again. A row that belongs among the
/// others, as a card does under the message it was made from, comes in
/// there, and the reader's place is held (`ChatHeldRows`).
///
/// An event or date poll card made in the chat rises in the same way, once
/// its room has begun to open; one the reader made waits for its form to
/// slide away (Motion 51 · A card settles into the chat, Chat piece 7).
///
/// Chat piece 1: a sent text message can be swiped right to answer it
/// ([onReply], Motion 40), a reply shows its quote, and tapping the quote
/// takes the thread to the original ([onJump], Motion 41). While the
/// reader is further up, the messages that land are counted on the "3
/// new" pill above the message box (V2ChatNewBelow), which glides down to
/// them and clears once the newest is in view. After a jump the pill reads
/// "Back to newest" ([jump]).
///
/// Limits piece 1: [top] sits above the oldest row, as the line where a
/// lapsed group's locked messages start does (V2CrewChatLocked), and with
/// [olderFadeIn] an older page fades in as it comes, as the messages a
/// renewal unlocks do (Motion 75 · Longer polls, older messages). The
/// line that warns before they are deleted is a row like any grey line.
///
/// Search piece 1: a chat a search result opened opens on that message
/// ([openOn]) and not on the newest: the anchor sits under it, so it is at
/// the bottom of the view from the first frame, with the newer rows under
/// the fold. While the rows are a stretch of the past ([past]) the page
/// after the last row is asked for as the reader nears it ([onNearNewest])
/// and comes in under the anchor, as the older page does above, and
/// nothing counts as new. The round arrow takes the chat to its newest
/// ([onToNewest], V2SearchFoundCrew).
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
    required this.card,
    required this.onRetry,
    required this.onNearOldest,
    required this.jump,
    this.onReply,
    required this.onJump,
    this.top,
    this.olderFadeIn = false,
    this.openOn,
    this.past = false,
    this.onNearNewest,
    this.onToNewest,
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

  /// A crew chat's card (Chat piece 2): a headcount, or the event one
  /// became. A folded headcount folds away here, its gap with it.
  final Widget Function(ChatCardRow row) card;

  /// Sends a failed message again.
  final void Function(ChatTextRow row) onRetry;

  /// The reader is about a screen from the oldest row: read the page
  /// before it, if there is one. Called as often as that holds; false when
  /// the read failed, and then not again until the reader starts another
  /// scroll.
  final Future<bool> Function() onNearOldest;

  /// Jumps to a quote's original, and the way back.
  final ChatJump jump;

  /// Starts a reply to a sent message; null where there's no message box,
  /// when no message can be swiped.
  final ValueChanged<ChatMessage>? onReply;

  /// Takes the thread to a quote's original, by its id.
  final ValueChanged<String> onJump;

  /// Above the oldest row, in the thread's margins, or null for nothing.
  final Widget? top;

  /// Whether the rows of an older page fade in over `durationFast` as
  /// they come in above, rather than simply being there.
  final bool olderFadeIn;

  /// The message the thread opens on, by its id, in place of the newest:
  /// the one a search result opened it for. Null opens on the newest.
  final String? openOn;

  /// Whether the rows are a stretch of the past, with newer messages not
  /// among them.
  final bool past;

  /// In the past, the reader is about a screen from the last row: read
  /// the page after it. False when the read failed, as [onNearOldest].
  final Future<bool> Function()? onNearNewest;

  /// Takes the chat to its newest messages, from the round arrow.
  final VoidCallback? onToNewest;

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  /// Every row's key seen so far, and the ones that came in later, each
  /// with whether its room grows.
  final _seen = <String>{};

  /// Your newest sent message in the thread, which piece 6's chips may
  /// rise under (`SuggestSlot`); set on each build.
  String? _newestOwnId;
  final _arrived = <String, bool>{};

  /// The rows that came in while the reader was further up: the list
  /// under the anchor.
  final _below = <String>{};
  final _anchor = UniqueKey();

  /// The messages that came while the reader was further up and haven't
  /// been scrolled down to: the "3 new" pill's count.
  final _unseen = <String>{};

  /// Whether a card the reader made can land: once its form is away.
  final _landing = CardLandingClear();

  /// Whether an older page failed to read during this scroll, and a
  /// newer one.
  bool _olderHeld = false;
  bool _newerHeld = false;

  /// The rows of an older page still to fade in ([ChatThreadView
  /// .olderFadeIn]): each leaves as it is first built.
  final _fadesIn = <String>{};

  /// On [ChatThreadView.top], the far end of the list above the anchor.
  static const _topKey = ValueKey<Type>(ChatThreadView);

  @override
  void initState() {
    super.initState();
    _seen.addAll([for (final row in widget.rows) row.key]);
    _openOn();
    widget.scroll.addListener(_scrolled);
    widget.jump.addListener(_jumped);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _landing.covered(
      covered: !(ModalRoute.isCurrentOf(context) ?? true),
      still: ReduceMotion.isOn(context),
    );
  }

  @override
  void dispose() {
    _landing.dispose();
    widget.scroll.removeListener(_scrolled);
    widget.jump.removeListener(_jumped);
    super.dispose();
  }

  /// Opened on a message, the rows after it start under the anchor, as
  /// the ones that come while the reader is further up do: that message
  /// is the last row above it, at the bottom of the view.
  void _openOn() {
    final id = widget.openOn;
    if (id == null) return;
    final rows = widget.rows;
    final on = rows.indexWhere((row) => _messageOf(row)?.id == id);
    if (on < 0) return;
    _below.addAll([for (var i = on + 1; i < rows.length; i++) rows[i].key]);
  }

  /// The sent message [row] shows, if it shows one.
  static ChatMessage? _messageOf(ChatRow row) => switch (row) {
    ChatTextRow(:final message) => message,
    ChatCardRow(:final message) ||
    ChatLineRow(:final message) ||
    ChatMadeRow(:final message) ||
    ChatUnknownRow(:final message) => message,
    ChatDayRow() || ChatNewRow() => null,
  };

  /// A jump started or ended: the thread reaches further, or the pill
  /// changes.
  void _jumped() => setState(() {});

  /// Back at the newest, nothing below is unseen, and there's nothing to
  /// go back down to.
  void _scrolled() {
    if (!widget.scroll.restsAtNewest) return;
    if (_unseen.isNotEmpty) setState(_unseen.clear);
    widget.jump.reachedNewest();
  }

  /// Down to the newest, from the "3 new" pill.
  Future<void> _toNewest() async {
    await widget.scroll.toNewest(context);
    if (mounted) _scrolled();
  }

  /// Back down after a jump, from the "Back to newest" pill.
  Future<void> _back() async {
    await widget.jump.back(context);
    if (mounted) _scrolled();
  }

  /// Whether [row] counts as a new message on the pill: a friend's, or a
  /// grey line. Your own take you down to them.
  static bool _counts(ChatRow row) =>
      (row is ChatTextRow && !row.own) ||
      (row is ChatCardRow && !row.own && !row.folded) ||
      row is ChatLineRow ||
      row is ChatMadeRow ||
      row is ChatUnknownRow;

  @override
  void didUpdateWidget(ChatThreadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Read on to the newest: the reader may be there already.
    if (oldWidget.past && !widget.past) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrolled();
      });
    }
    final rows = widget.rows;
    // Rows above the first message already seen are an older page, shown
    // as they are; a day or the New line doesn't count as seen, since it
    // moves up above the page that comes in.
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
        if (widget.olderFadeIn) _fadesIn.add(key);
      } else {
        fresh.add(key);
      }
    }
    if (fresh.isEmpty) return;
    // In the past what comes under the last row is the page after it,
    // not news: it is simply there, under the anchor, and nothing moves.
    if (widget.past || oldWidget.past) {
      _seen.addAll(fresh);
      _below.addAll(fresh);
      return;
    }
    final atNewest = widget.scroll.atNewest;
    // Resting at the newest, the two lists become one again. The rows that
    // change lists are built anew, and show as they are: none rises twice.
    if (widget.scroll.restsAtNewest) {
      _below.forEach(_arrived.remove);
      _below.clear();
    } else {
      _below.addAll(fresh);
      // On the way to the newest, what comes in is gone on to after: it
      // isn't left unseen under a pill.
      if (!atNewest) {
        final byKey = {for (final row in rows) row.key: row};
        _unseen.addAll(fresh.where((key) => _counts(byKey[key]!)));
      }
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
    final top = widget.top;
    var split = rows.length;
    while (split > 0 && _below.contains(rows[split - 1].key)) {
      split--;
    }
    final at = {for (var i = 0; i < rows.length; i++) rows[i].key: i};
    _newestOwnId = rows.reversed
        .whereType<ChatTextRow>()
        .where((row) => row.own && row.message != null)
        .firstOrNull
        ?.message
        ?.id;
    // Reading further up, what shows keeps its place.
    final holds = !widget.scroll.atNewest;
    int? indexOf(Key key) => key is ValueKey<String> ? at[key.value] : null;
    final thread = NotificationListener<ScrollNotification>(
      onNotification: (note) {
        // A new scroll may try a failed page again.
        if (note is ScrollStartNotification && note.depth == 0) {
          _olderHeld = false;
          _newerHeld = false;
        }
        if (note is ScrollUpdateNotification) {
          _nearEnds(note.metrics, note.depth);
        }
        return false;
      },
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (note) => _nearEnds(note.metrics, note.depth),
        child: CustomScrollView(
          controller: widget.scroll,
          reverse: true,
          center: _anchor,
          scrollCacheExtent: widget.jump.reaching
              ? const ScrollCacheExtent.viewport(
                  ChatReplyAmounts.jumpReachScreens,
                )
              : null,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            // Under the anchor, top to bottom.
            SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space2),
              sliver: ChatHeldRows(
                rows: [for (var j = split; j < rows.length; j++) rows[j].key],
                holds: holds,
                list: SliverList(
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
            ),
            // Above it, bottom to top.
            SliverPadding(
              key: _anchor,
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              sliver: ChatHeldRows(
                rows: [for (var i = split - 1; i >= 0; i--) rows[i].key],
                holds: holds,
                list: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => i == split
                        ? ContentMargins(key: _topKey, child: top!)
                        : _item(context, split - 1 - i),
                    childCount: split + (top == null ? 0 : 1),
                    findChildIndexCallback: (key) {
                      if (key == _topKey) return top == null ? null : split;
                      final index = indexOf(key);
                      return index == null || index >= split
                          ? null
                          : split - 1 - index;
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final unseen = rows.where((row) => _unseen.contains(row.key)).length;
    final words = AppLocalizations.of(context);
    final toNewest = widget.jump.awayOnFound ? widget.onToNewest : null;
    return Stack(
      children: [
        Positioned.fill(child: thread),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: AppSpacing.space4,
          child: Center(
            child: ChatNewBelowPill(
              label: toNewest != null
                  ? null
                  : unseen > 0
                  ? words.chatNewBelow(unseen)
                  : widget.jump.backTo != null
                  ? words.chatBackToNewest
                  : null,
              onTap: unseen > 0 ? _toNewest : _back,
            ),
          ),
        ),
        // In a chat a search result opened, the round arrow does the
        // pills' job until the reader is back at the newest.
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: AppSpacing.space4,
          child: Center(
            child: ChatToNewestButton(
              shown: toNewest != null,
              onTap: toNewest ?? _toNewest,
            ),
          ),
        ),
      ],
    );
  }

  /// Both ends: the oldest row, and in the past the last one.
  bool _nearEnds(ScrollMetrics metrics, int depth) {
    _nearOldest(metrics, depth);
    final onNearNewest = widget.onNearNewest;
    if (depth == 0 &&
        widget.past &&
        onNearNewest != null &&
        !_newerHeld &&
        metrics.extentBefore < metrics.viewportDimension) {
      unawaited(
        onNearNewest().then((read) {
          if (!read) _newerHeld = true;
        }),
      );
    }
    return false;
  }

  /// Asks for the older page when the reader is within a screen of the
  /// oldest row, unless one failed during this scroll: offline, it tries
  /// once a scroll, not on every frame of it.
  bool _nearOldest(ScrollMetrics metrics, int depth) {
    if (depth == 0 &&
        !_olderHeld &&
        metrics.extentAfter < metrics.viewportDimension) {
      unawaited(
        widget.onNearOldest().then((read) {
          if (!read) _olderHeld = true;
        }),
      );
    }
    return false;
  }

  /// The row at [index], oldest first, in its margins and gap.
  Widget _item(BuildContext context, int index) {
    final rows = widget.rows;
    final row = rows[index];
    final card = switch (row) {
      ChatMadeRow(
        line: ChatLineMade(
          made: ChatMade.event || ChatMade.poll,
          :final actorId,
        ),
      ) =>
        (own: actorId != null && actorId == widget.viewerId),
      _ => null,
    };
    return ChatArrival(
      key: ValueKey(row.key),
      arrives: _arrived.containsKey(row.key),
      grows: _arrived[row.key] ?? false,
      risesAfter: card == null ? Duration.zero : AppDurations.durationFast,
      startsWhen: (card?.own ?? false) ? _landing : null,
      onArrived: () => _arrived.remove(row.key),
      child: _FadesInOnce(
        id: row.key,
        waiting: _fadesIn,
        child: ContentMargins(child: _folds(row, _spaced(context, index))),
      ),
    );
  }

  /// The row at [index] under its gap.
  Widget _spaced(BuildContext context, int index) {
    final rows = widget.rows;
    final row = rows[index];
    return Padding(
      padding: EdgeInsets.only(
        top: index == 0 ? 0 : _gapAbove(rows[index - 1], row),
      ),
      child: _row(context, row),
    );
  }

  /// A headcount that became an event folds away with its gap (Motion 43);
  /// anything else is as it is.
  static Widget _folds(ChatRow row, Widget spaced) =>
      row is ChatCardRow ? Unfold(open: !row.folded, child: spaced) : spaced;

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
      // Someone's birthday (Birthday piece 1): its own sunny line.
      ChatLineRow(
        message: ChatMessage(line: ChatLineBirthdayToday(:final personName)),
      ) =>
        BirthdayTodayMark(name: personName),
      // Before a lapsed group's older messages go (limits-1): the grey
      // line, in from the sides as the board draws it.
      ChatLineRow(message: ChatMessage(line: final ChatLineClearing line)) =>
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space6),
          child: ChatLineMark(
            words: words.chatLineText(
              line,
              widget.zone,
              viewerId: widget.viewerId,
              twentyFourHour: twentyFourHour,
            ),
          ),
        ),
      ChatLineRow(:final message) => ChatLineMark(
        words: words.chatLineText(
          message.line!,
          widget.zone,
          viewerId: widget.viewerId,
          twentyFourHour: twentyFourHour,
        ),
      ),
      ChatUnknownRow() => ChatLineMark(
        words: words.chatUnknownKind(AppConfig.appName),
      ),
      // Chat piece 4's line, or piece 5's card.
      final ChatMadeRow made => MadeCard(
        row: made,
        viewerId: widget.viewerId,
        line: MadeLineText(row: made, viewerId: widget.viewerId),
      ),
      final ChatTextRow text => _text(text, words, twentyFourHour),
      final ChatCardRow card => widget.card(card),
    };
  }

  Widget _text(ChatTextRow row, AppLocalizations words, bool twentyFourHour) {
    final time = words.eventClockTime(
      widget.zone.wallClock(row.at),
      twentyFourHour: twentyFourHour,
    );
    Widget wrap(Widget bubble) => widget.wrap(row, bubble);
    final quote = _quote(row);
    final mentions = [
      for (final id in row.message?.mentions ?? row.entry?.mentions ?? [])
        widget.senderOf(id).name,
    ];
    final message = row.message;
    // Only a sent text message can be answered: not one still waiting,
    // nor one you reported.
    final onReply = widget.onReply;
    final answerable = message != null && !row.reported && onReply != null;
    Widget swipe(Widget child) => ChatSwipeToReply(
      onReply: answerable ? () => onReply(message) : null,
      child: child,
    );
    if (row.own) {
      // Piece 6's chips rise in the slot under it: one under every message
      // of yours, so the row keeps its place in the tree as it sends.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ChatOwnMessage(
            row: row,
            time: time,
            wrap: wrap,
            onRetry: () => widget.onRetry(row),
            quote: quote,
            mentions: mentions,
            swipe: swipe,
          ),
          SuggestSlot(
            row: row,
            newest: message != null && message.id == _newestOwnId,
          ),
        ],
      );
    }
    final sender = widget.senderOf(row.authorId);
    return ChatFriendMessage(
      row: row,
      name: sender.name,
      color: sender.color,
      time: time,
      wrap: wrap,
      quote: quote,
      mentions: mentions,
      swipe: swipe,
    );
  }

  /// A reply's quote: of the message sent, or of the one still waiting.
  Widget? _quote(ChatTextRow row) {
    final message = row.message;
    final entry = row.entry;
    final ChatReplyOf replyOf;
    if (message != null) {
      if (!message.isReply) return null;
      replyOf = message.replyOf;
    } else if (entry?.replyToId case final replyToId?) {
      replyOf = (room: entry!.room, replyToId: replyToId, quotedId: replyToId);
    } else {
      return null;
    }
    return ChatReplyQuote(
      replyOf: replyOf,
      own: row.own,
      viewerId: widget.viewerId,
      nameOf: (id) => widget.senderOf(id).name,
      onJump: widget.onJump,
    );
  }
}

/// A row that fades in over `durationFast` the first time it is built, if
/// its [id] is among [waiting], which it then leaves: a row of an older
/// page that came in where the reader is looking (Motion 75: "older
/// messages fade in above"). Any other row is simply there, and so is
/// this one when it is built again.
class _FadesInOnce extends StatefulWidget {
  const _FadesInOnce({
    required this.id,
    required this.waiting,
    required this.child,
  });

  final String id;
  final Set<String> waiting;
  final Widget child;

  @override
  State<_FadesInOnce> createState() => _FadesInOnceState();
}

class _FadesInOnceState extends State<_FadesInOnce>
    with SingleTickerProviderStateMixin {
  AnimationController? _run;
  CurvedAnimation? _fade;

  @override
  void initState() {
    super.initState();
    if (!widget.waiting.remove(widget.id)) return;
    final run = _run = AnimationController(
      vsync: this,
      animationBehavior: ReduceMotion.behavior,
      duration: AppDurations.durationFast,
    )..forward();
    _fade = CurvedAnimation(parent: run, curve: AppEasing.easeSettle);
  }

  @override
  void dispose() {
    _fade?.dispose();
    _run?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade ?? kAlwaysCompleteAnimation,
    child: widget.child,
  );
}
