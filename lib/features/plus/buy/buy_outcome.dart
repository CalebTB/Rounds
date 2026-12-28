/// What happened on the Buy screen, which it closes with
/// (`context.push<BuyOutcome>`). Closing with nothing, as Android's back
/// does, counts as [nothing].
enum BuyOutcome {
  /// Rounds+ was bought here, and the thank-you was seen.
  bought,

  /// Restore found it, and it is on again. The toast on the page under it
  /// is the Buy screen's own.
  restored,

  /// Neither.
  nothing,
}
