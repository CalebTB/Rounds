/// Remembers, per person on this phone, which birthday cards' envelopes
/// have come up, so each comes up once (bday-1, Decided 14). Remembered
/// from the moment the envelope rises, so Later, a quick close or a crash
/// never brings it back. A second phone keeps its own, and shows it once
/// too. No server table.
abstract interface class EnvelopeMemory {
  /// The plans whose envelope [personId] has seen on this phone.
  Future<Set<String>> shown(String personId);

  /// Remembers that [planId]'s envelope came up for [personId].
  Future<void> remember(String personId, String planId);
}

/// Remembers in memory only, for as long as the app runs: for tests.
class MemoryEnvelopeMemory implements EnvelopeMemory {
  final _shown = <String, Set<String>>{};

  @override
  Future<Set<String>> shown(String personId) async => {...?_shown[personId]};

  @override
  Future<void> remember(String personId, String planId) async =>
      (_shown[personId] ??= {}).add(planId);
}
