/// What the store says of a purchase, or of looking for an old one.
enum PlusStoreEvent {
  /// The server has the purchase, so the group has Rounds+, or has it
  /// back.
  turnedOn,

  /// Somebody else has to say yes first, as with Ask to Buy.
  waiting,

  /// It didn't go through, and nothing was charged.
  failed,

  /// The person closed the store's sheet.
  cancelled,

  /// This account never bought Rounds+, or it has ended.
  nothingToRestore,
}
