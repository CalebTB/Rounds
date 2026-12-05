import 'incoming_links.dart';

/// No links ever open the app: until `main.dart` puts the phone's own in
/// place, and in tests that don't give their own.
class NoIncomingLinks implements IncomingLinks {
  const NoIncomingLinks();

  @override
  Future<Uri?> initial() async => null;

  @override
  Stream<Uri> get later => const Stream.empty();
}
