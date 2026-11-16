/// Where invite links come from (the OS, or a fake in tests).
abstract interface class DeepLinkSource {
  /// Emits the link the app was launched with (if any) once, then every later
  /// link. A broadcast stream; listen early so a cold-start link is not missed.
  Stream<Uri> get links;
}

/// No links: the default, so tests and the demo profile need no plugin.
class NoDeepLinkSource implements DeepLinkSource {
  const NoDeepLinkSource();

  @override
  Stream<Uri> get links => const Stream<Uri>.empty();
}
