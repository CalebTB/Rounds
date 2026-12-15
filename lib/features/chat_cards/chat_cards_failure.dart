/// The chat's cards couldn't be read (Chat piece 5): out of reach, or
/// refused. The card keeps what it shows, or the grey line while it has
/// nothing, and reads again on the next change.
class ChatCardsFailure implements Exception {
  const ChatCardsFailure(this.cause);

  /// What went wrong underneath, for logs.
  final Object cause;

  @override
  String toString() => 'ChatCardsFailure($cause)';
}
