import 'event_limits.dart';
import 'name_limits.dart';
import 'santa_limits.dart';

/// The limits the server checks names, events and Secret Santa against,
/// readable signed out.
abstract interface class LimitsRepository {
  Future<NameLimits> nameLimits();

  Future<EventLimits> eventLimits();

  Future<SantaLimits> santaLimits();
}
