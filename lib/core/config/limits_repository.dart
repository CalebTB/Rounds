import 'bring_limits.dart';
import 'chat_limits.dart';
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

  Future<MoneyLimits> moneyLimits();

  Future<BringLimits> bringLimits();
}
