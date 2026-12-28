/// What a cost is on (`kind` in `balance_items` and `money_activity`).
enum CostKind {
  /// An event, as every cost was before plus-3.
  event,

  /// A group's Rounds+ pass: one charge of Apple's, shared out by whoever
  /// bought it (plus-3). It is on no event.
  pass;

  /// The kind the server calls [name]. A row that doesn't say is an
  /// event's. Throws a [FormatException] for one this build doesn't know.
  static CostKind fromServer(String? name) => switch (name) {
    null || 'event' => event,
    'pass' => pass,
    _ => throw FormatException('not a kind of cost', name),
  };
}
