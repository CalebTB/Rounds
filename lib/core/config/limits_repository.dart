import 'name_limits.dart';

/// The limits the server checks names against, readable signed out.
abstract interface class LimitsRepository {
  Future<NameLimits> nameLimits();
}
