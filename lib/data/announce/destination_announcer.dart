/// Speaks the destination sentence before the maps app opens.
abstract interface class DestinationAnnouncer {
  /// Speaks [text]. Completes when speech finishes, on any error (swallowed),
  /// after [stop], or after the implementation's timeout (default 8 s). Never
  /// throws.
  /// Calling it while another announcement is in progress stops that one first.
  Future<void> announce(String text);

  /// Stops the current announcement, if any. A pending [announce] future
  /// completes promptly (it does not throw). Idempotent; no-op when idle.
  Future<void> stop();
}
