import '../../../core/links/event_links.dart';

/// The guest link someone opened in the app and hasn't claimed yet, kept on
/// the phone (Sprint 17), so signing in through the mail app, or the app
/// being closed meanwhile, doesn't lose it, as a pending invite is kept.
abstract interface class PendingGuestClaimStore {
  /// The link's code and token, or null when there is none.
  Future<EventLinkTap?> read();

  Future<void> write(String code, String token);

  Future<void> clear();
}
