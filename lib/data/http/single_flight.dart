/// Runs an async action at most once at a time: callers that arrive while it
/// is running await the same future instead of starting another run.
class SingleFlight<T> {
  Future<T>? _inFlight;

  /// Whether a run is in progress.
  bool get isRunning => _inFlight != null;

  Future<T> run(Future<T> Function() action) {
    final running = _inFlight;
    if (running != null) return running;
    late final Future<T> tracked;
    tracked = action().whenComplete(() {
      if (identical(_inFlight, tracked)) _inFlight = null;
    });
    _inFlight = tracked;
    return tracked;
  }
}
