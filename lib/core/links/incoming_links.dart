/// Links that open the app: an invite link tapped in Messages, or a QR
/// scanned with the camera (Sprint 13). The sign-in email's link is
/// `supabase_flutter`'s own: it hears it and signs in by itself, so a
/// reader here ignores anything `InviteLinks.codeIn` doesn't read.
abstract interface class IncomingLinks {
  /// The link that started the app, or null when it was opened another way.
  Future<Uri?> initial();

  /// Each link that opens the app while it is running, in the background
  /// or in front.
  Stream<Uri> get later;
}
