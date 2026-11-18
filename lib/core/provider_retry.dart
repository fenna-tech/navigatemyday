/// Disables Riverpod's automatic retry of failing providers.
///
/// Riverpod 3 retries a provider that throws (or whose future or stream
/// fails) with an exponential backoff by default; Riverpod 2 did not. The app
/// relies on a failure staying an error until the user retries or the source
/// emits again (for example the Places error card with Retry, P-R47), and
/// background retries would also leave timers running. Pass this as
/// `retry: noProviderRetry` to every `ProviderContainer` the app creates so the
/// Riverpod 2 behavior is kept app-wide.
Duration? noProviderRetry(int retryCount, Object error) => null;
