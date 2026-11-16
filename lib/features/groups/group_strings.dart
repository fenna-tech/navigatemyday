import 'package:navigatemyday/data/groups/app_failure.dart';

// TODO(M5): move to lib/l10n/*.arb

/// User-facing strings of the Groups feature before l10n exists (M5).
abstract final class GroupStrings {
  /// Friendly copy for a failed data-layer call (G-R40). Never shows the raw
  /// server or exception text.
  static String failure(AppFailure f) => switch (f) {
    OfflineFailure() => "You're offline. Check your connection and try again.",
    TimeoutFailure() => 'The server took too long to respond. Try again.',
    UnauthorizedFailure() => 'You no longer have access to this group.',
    ForbiddenFailure() => "You don't have permission to do that.",
    NotFoundFailure() => 'This group or item no longer exists.',
    ConflictFailure() =>
      'This was changed somewhere else. Refresh and try again.',
    GoneFailure() => 'Your groups are out of date. Pull down to refresh.',
    BadRequestFailure() =>
      "Something about that didn't look right. Check it and try again.",
    ServerFailure() ||
    InvalidResponseFailure() ||
    UnknownFailure() ||
    SignedOutFailure() ||
    NeedsReauthFailure() ||
    NotConfiguredFailure() ||
    CancelledFailure() =>
      'Something went wrong on our end. Try again in a moment.',
    StorageFailure() => "Couldn't read secure storage on this device.",
  };

  /// One-time notice when a group disappears (G-R16, G-R50).
  static String removedNotice(String name) => 'You\'re no longer in "$name".';
}
