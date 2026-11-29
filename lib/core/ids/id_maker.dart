import 'random_uuid.dart';

/// Makes fresh ids for rows the phone names before it saves them, such as
/// a new event's (Sprint 2, decision 23).
///
/// Features make ids through this, never `randomUuid` directly, so a test
/// can say which ids come out (`.claude/rules/tests.md`).
abstract interface class IdMaker {
  /// A new id, never handed out before.
  String newId();
}

/// The phone's own: a version 4 UUID from its secure random source.
class SecureIdMaker implements IdMaker {
  const SecureIdMaker();

  @override
  String newId() => randomUuid();
}
