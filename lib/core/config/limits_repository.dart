import 'event_limits.dart';
import 'name_limits.dart';
import 'poll_limits.dart';
import 'santa_limits.dart';

/// The limits the server checks names, events, Secret Santa and date polls
/// against,
/// readable signed out.
abstract interface class LimitsRepository {
  Future<NameLimits> nameLimits();

  Future<EventLimits> eventLimits();

  Future<SantaLimits> santaLimits();

  Future<PollLimits> pollLimits();
}
