/// Group invite links (pure Dart; no Flutter import).
///
/// Invite URL: `https://fenna.tech/join/<CODE>`; the legacy custom scheme
/// `navigatemyday://join/<CODE>` is still accepted. See
/// `docs/integrations/universal-links.md`.
abstract final class JoinLinks {
  static const String host = 'fenna.tech';
  static const String legacyScheme = 'navigatemyday';

  static final RegExp _codePattern = RegExp(r'^[A-Za-z0-9]{4,12}$');

  /// `https://fenna.tech/join/<CODE>` (code uppercased).
  static Uri inviteUrl(String code) => Uri(
    scheme: 'https',
    host: host,
    pathSegments: <String>['join', code.toUpperCase()],
  );

  /// The join code of an invite URI, uppercased, or null.
  ///
  /// Accepts `https://fenna.tech/join/<code>[/]` (host compared
  /// case-insensitively, scheme https only) and
  /// `navigatemyday://join/<code>[/]`. Query and fragment are ignored. URIs
  /// with a port or user info are rejected.
  static String? codeFromUri(Uri uri) {
    if (uri.hasPort || uri.userInfo.isNotEmpty) return null;
    final scheme = uri.scheme.toLowerCase();
    final String candidate;
    if (scheme == 'https') {
      if (uri.host.toLowerCase() != host) return null;
      final segments = _segments(uri);
      if (segments.length != 2 || segments[0] != 'join') return null;
      candidate = segments[1];
    } else if (scheme == legacyScheme) {
      // `navigatemyday://join/<code>`: "join" is the host, the code the path.
      if (uri.host.toLowerCase() != 'join') return null;
      final segments = _segments(uri);
      if (segments.length != 1) return null;
      candidate = segments[0];
    } else {
      return null;
    }
    return _codePattern.hasMatch(candidate) ? candidate.toUpperCase() : null;
  }

  /// For QR payloads and pasted text: an invite URL, or a bare 4 to 12
  /// character alphanumeric code. Returns the uppercased code, or null.
  static String? codeFromText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) return codeFromUri(uri);
    return _codePattern.hasMatch(trimmed) ? trimmed.toUpperCase() : null;
  }

  /// Path segments without the empty last one a single trailing slash
  /// produces (`/join/CODE/`). Other empty segments (`//`) stay and fail the
  /// shape checks.
  static List<String> _segments(Uri uri) {
    final segments = uri.pathSegments;
    if (segments.isNotEmpty && segments.last.isEmpty) {
      return segments.sublist(0, segments.length - 1);
    }
    return segments;
  }
}
