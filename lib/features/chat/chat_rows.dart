import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import 'chat_message.dart';
import 'chat_outbox.dart';

/// One row of the thread, top to bottom (MvpChat): a day, the New line, a
/// grey line, or a person's message. [key] stays the same for as long as
/// the row shows, so a row that is new can rise in (Motion 21), and your
/// waiting message keeps its place as it becomes the message sent.
@immutable
sealed class ChatRow {
  const ChatRow();

  String get key;
}

/// The day the messages under it were sent, on this phone's calendar.
final class ChatDayRow extends ChatRow {
  const ChatDayRow(this.day);

  final CalendarDay day;

  @override
  String get key => 'day ${day.isoDate}';
}

/// The coral line above the first unread message.
final class ChatNewRow extends ChatRow {
  const ChatNewRow();

  @override
  String get key => 'new';
}

/// A grey line for a plan change.
final class ChatLineRow extends ChatRow {
  const ChatLineRow(this.message);

  final ChatMessage message;

  @override
  String get key => 'line ${message.id}';
}

/// A plan made from a message (Chat piece 4): its grey line, or piece 5's
/// card in its place (`made_card.dart`), right under the message it came
/// from ([ChatLineMade.sourceId]), even when messages came in between.
/// Once that message is gone, or with none (made from the crew chat's +),
/// it sits where its own time puts it.
final class ChatMadeRow extends ChatRow {
  const ChatMadeRow(this.message);

  final ChatMessage message;

  ChatLineMade get line => message.line! as ChatLineMade;

  @override
  String get key => 'made ${message.id}';
}

/// A message of a kind this build can't show, which a newer build sent:
/// a grey line reading "Update Rounds to see this" in its place (chat
/// piece 1).
final class ChatUnknownRow extends ChatRow {
  const ChatUnknownRow(this.message);

  final ChatMessage message;

  @override
  String get key => 'unknown ${message.id}';
}

/// A card in a crew chat (Chat piece 2): a headcount, or the event one
/// became; a poll in either chat; or, in an event's, one of the cards
/// Rounds posts about its photos (photos-2), which is nobody's own. A
/// headcount that became an event the thread also shows is [folded]: it
/// folds away as the event's card rises in its place (Motion 43), and
/// stays folded.
final class ChatCardRow extends ChatRow {
  const ChatCardRow(this.message, {required this.own, this.folded = false});

  final ChatMessage message;

  /// Whether the signed-in person asked it, or made the event.
  final bool own;
  final bool folded;

  ChatCard get card => message.card!;

  @override
  String get key => 'card ${message.id}';
}

/// What shows under your own message: its time, "Waiting to send", or
/// "Not sent. Tap to retry." (Motion 21).
enum ChatOwnStatus { time, waiting, failed }

/// A person's message: sent ([message]), or yours waiting in the outbox
/// ([entry]). Consecutive messages from one person sit together as a run
/// ([startsRun], [endsRun]): a friend's name and time over the first,
/// their face beside the last; your time under the last.
final class ChatTextRow extends ChatRow {
  const ChatTextRow({
    required this.authorId,
    required this.own,
    required this.body,
    required this.at,
    required this.startsRun,
    required this.endsRun,
    this.message,
    this.entry,
    this.reported = false,
    this.status = ChatOwnStatus.time,
  });

  final String authorId;
  final bool own;
  final String body;

  /// When it was sent, or typed while it waits.
  final DateTime at;
  final bool startsRun;
  final bool endsRun;

  /// The message the server has; null while it waits.
  final ChatMessage? message;

  /// The waiting message; null once sent.
  final ChatOutboxEntry? entry;

  /// Whether you reported it: "You reported this message" in its place.
  final bool reported;

  /// For your own: what shows under it.
  final ChatOwnStatus status;

  /// Whether it is still in the outbox.
  bool get waits => entry != null;

  @override
  String get key {
    final clientId = entry?.clientId ?? message?.clientId;
    return own && clientId != null ? 'own $clientId' : 'text ${message!.id}';
  }

  ChatTextRow _run({required bool startsRun, required bool endsRun}) =>
      ChatTextRow(
        authorId: authorId,
        own: own,
        body: body,
        at: at,
        startsRun: startsRun,
        endsRun: endsRun,
        message: message,
        entry: entry,
        reported: reported,
        status: status,
      );
}

/// The thread's rows: the sent messages oldest first, then your waiting
/// ones, with a day row wherever the day changes on this phone, and the
/// New line above [firstUnreadId]. A grey line this build can't word is
/// left out; a message of a kind it can't show reads "Update Rounds to see
/// this" ([ChatUnknownRow]). A card is a [ChatCardRow], a headcount that
/// became an event in the thread folded. A plan made from a message is a
/// [ChatMadeRow] right under that message. A waiting message the server already has (the same client
/// id) shows once, as sent.
///
/// A message joins the run before it when it comes from the same person
/// within `ChatTiming.runBreak` of the last, with nothing between them,
/// and both are sent; a waiting message stands alone, its status under it.
List<ChatRow> chatRows({
  required List<ChatMessage> messages,
  required Set<String> reported,
  required String? firstUnreadId,
  required List<ChatOutboxEntry> waiting,
  required Set<String> sending,
  required String? viewerId,
  required PhoneTimeZone zone,
}) {
  final sentIds = {for (final message in messages) ?message.clientId};
  // The headcounts whose event's card is in the thread.
  final madeEvents = {
    for (final message in messages)
      if (message.card case ChatEventCard(:final headcountId?)) headcountId,
  };
  final rows = <ChatRow>[];
  CalendarDay? lastDay;
  void dayOf(DateTime at) {
    final day = zone.dayOf(at);
    if (day != lastDay) rows.add(ChatDayRow(day));
    lastDay = day;
  }

  // Chat piece 4's lines, under the message each came from while it is
  // in the thread.
  final present = {
    for (final message in messages)
      if (!message.isSystem) message.id,
  };
  final under = <String, List<ChatMessage>>{};
  for (final message in messages) {
    if (message.line case ChatLineMade(
      :final sourceId?,
    ) when present.contains(sourceId)) {
      (under[sourceId] ??= []).add(message);
    }
  }
  void addMade(ChatMessage message) {
    if (message.id == firstUnreadId) rows.add(const ChatNewRow());
    rows.add(ChatMadeRow(message));
  }

  for (final message in messages) {
    if (message.isSystem && message.line == null) continue;
    final line = message.line;
    if (line is ChatLineMade) {
      // Under its message, which places it; or at its own time.
      if (present.contains(line.sourceId)) continue;
      dayOf(message.sentAt);
      addMade(message);
      continue;
    }
    _add(
      rows,
      message,
      dayOf: dayOf,
      firstUnreadId: firstUnreadId,
      madeEvents: madeEvents,
      reported: reported,
      viewerId: viewerId,
    );
    under[message.id]?.forEach(addMade);
  }
  for (final entry in waiting) {
    if (sentIds.contains(entry.clientId)) continue;
    dayOf(entry.createdAt);
    rows.add(
      ChatTextRow(
        authorId: entry.authorId,
        own: true,
        body: entry.body,
        at: entry.createdAt,
        startsRun: true,
        endsRun: true,
        entry: entry,
        status: entry.failed
            ? ChatOwnStatus.failed
            : sending.contains(entry.clientId)
            ? ChatOwnStatus.time
            : ChatOwnStatus.waiting,
      ),
    );
  }
  return _runs(rows);
}

/// The row for [message], with its day and the New line above it.
void _add(
  List<ChatRow> rows,
  ChatMessage message, {
  required void Function(DateTime at) dayOf,
  required String? firstUnreadId,
  required Set<String> madeEvents,
  required Set<String> reported,
  required String? viewerId,
}) {
  // A folded headcount takes no room, so it brings no day of its own.
  if (message.card case ChatHeadcountCard(
    :final headcountId,
  ) when madeEvents.contains(headcountId)) {
    rows.add(ChatCardRow(message, own: false, folded: true));
    return;
  }
  dayOf(message.sentAt);
  if (message.id == firstUnreadId) rows.add(const ChatNewRow());
  if (message.isSystem) {
    rows.add(ChatLineRow(message));
    return;
  }
  if (message.isUnknown) {
    rows.add(ChatUnknownRow(message));
    return;
  }
  if (message.card != null) {
    rows.add(
      ChatCardRow(
        message,
        own: message.authorId != null && message.authorId == viewerId,
      ),
    );
    return;
  }
  rows.add(
    ChatTextRow(
      authorId: message.authorId ?? '',
      own: message.authorId != null && message.authorId == viewerId,
      body: message.body,
      at: message.sentAt,
      startsRun: true,
      endsRun: true,
      message: message,
      reported: reported.contains(message.id),
    ),
  );
}

/// Marks where each run starts and ends.
List<ChatRow> _runs(List<ChatRow> rows) {
  bool joins(ChatRow before, ChatRow row) =>
      before is ChatTextRow &&
      row is ChatTextRow &&
      !before.waits &&
      !row.waits &&
      before.authorId == row.authorId &&
      row.at.difference(before.at) <= ChatTiming.runBreak;
  return [
    for (var i = 0; i < rows.length; i++)
      switch (rows[i]) {
        final ChatTextRow row => row._run(
          startsRun: i == 0 || !joins(rows[i - 1], row),
          endsRun: i == rows.length - 1 || !joins(row, rows[i + 1]),
        ),
        final other => other,
      },
  ];
}
