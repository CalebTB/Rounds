import 'bring_limits.dart';
import 'chat_limits.dart';
import 'chat_poll_limits.dart';
import 'event_limits.dart';
import 'money_limits.dart';
import 'name_limits.dart';
import 'poll_limits.dart';
import 'santa_limits.dart';

/// The limits the server checks names, events, Secret Santa, date polls
/// chat messages, money and the bring list against, readable signed out.
abstract interface class LimitsRepository {
  Future<NameLimits> nameLimits();

  Future<EventLimits> eventLimits();

  Future<SantaLimits> santaLimits();

  Future<PollLimits> pollLimits();

  Future<ChatLimits> chatLimits();

  /// How many days a crew chat's message is kept after it was sent
  /// (`crew_chat_keep_days`, Chat piece 2): a nightly job clears it then.
  Future<int> crewChatKeepDays();

  /// A chat poll's most choices and a choice's longest label (Chat piece
  /// 2).
  Future<ChatPollLimits> chatPollLimits();

  Future<MoneyLimits> moneyLimits();

  Future<BringLimits> bringLimits();

  /// A birthday card note's most characters (`birthday_note_max_length`,
  /// bday-1, Decided 5), counted as the server counts them, in code points.
  Future<int> birthdayNoteMaxLength();
}
