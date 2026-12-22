/// What an Expense screen opened from, when its back button names
/// something other than the tab it is in (`AppRoutes.expenseOn`'s
/// [AppRoutes.expenseBackQuery]):
///   * [event]: the event page's Costs card; back names the event, as
///     MvpExpense's "‹ Friendsgiving";
///   * [owed]: Owed to you's list of what they owe; back reads "Owed to
///     you";
///   * [chat]: the grey line that names it in its event's chat; back reads
///     "Chat", and the cost's summary glows once (Motion 52).
///
/// With neither, as from Activity, the bell or a push, back names the tab:
/// "Money" or "Home".
enum ExpenseBack {
  event,
  owed,
  chat;

  /// The one [wire] names, or null for none or one not known.
  static ExpenseBack? fromWire(String? wire) =>
      wire == null ? null : values.asNameMap()[wire];

  /// How it is written in the query.
  String get wire => name;
}
