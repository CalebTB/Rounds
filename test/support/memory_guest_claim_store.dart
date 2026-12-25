import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/features/one_offs/claim/pending_guest_claim_store.dart';

/// The pending guest claim kept in memory, for a test (Sprint 17).
class MemoryGuestClaimStore implements PendingGuestClaimStore {
  EventLinkTap? kept;

  @override
  Future<EventLinkTap?> read() async => kept;

  @override
  Future<void> write(String code, String token) async =>
      kept = (code: code, token: token);

  @override
  Future<void> clear() async => kept = null;
}
