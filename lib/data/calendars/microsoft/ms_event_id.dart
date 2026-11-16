/// App-side id of a Microsoft Graph event: `ms:<eventId>`.
///
/// The Graph event id is opaque and can contain `/`, `+` and `=`, so it is
/// always percent-encoded before it becomes a URL path segment.
abstract final class MsEventId {
  /// The prefix every Microsoft event id carries.
  static const String prefix = 'ms:';

  /// `ms:<rawId>`.
  static String format(String rawId) => '$prefix$rawId';

  /// The Graph event id inside [id], or null when [id] is not a Microsoft
  /// event id (no `ms:` prefix) or has an empty raw id.
  static String? tryParse(String id) {
    if (!id.startsWith(prefix) || id.length == prefix.length) return null;
    return id.substring(prefix.length);
  }

  /// [segment] (an event or calendar id) as one URL path segment.
  static String pathSegment(String segment) => Uri.encodeComponent(segment);
}
