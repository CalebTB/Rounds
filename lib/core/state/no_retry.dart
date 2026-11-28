/// Riverpod 3 retries a failed provider by itself, again and again. Rounds
/// doesn't: a failed load shows its error state with Try again, or a
/// problem toast with Retry, and only the person starts it again
/// (ErrorState README, "Retry does the same request again").
///
/// Pass it as a provider's `retry:`.
Duration? noAutomaticRetry(int retryCount, Object error) => null;
