import 'event_limits.dart';
import 'name_limits.dart';

/// The limits the server checks names and events against, readable signed
/// out.
abstract interface class LimitsRepository {
  Future<NameLimits> nameLimits();

  Future<EventLimits> eventLimits();
}
