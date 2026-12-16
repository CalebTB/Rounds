/// What a message can be turned into (Chat piece 4, Builds 1): the hold
/// menu's plan actions, and piece 6's chips. Each opens its usual form,
/// filled in from the message; nothing is made without a tap.
enum PlanAction {
  /// Add to bring list: a sheet (Part B).
  bring,

  /// Split it: money-1's Split the cost (Part C). Your own message only.
  split,

  /// Make an event: New event (Part C).
  event,

  /// Start a date poll: Find a date (Part C).
  poll,
}
