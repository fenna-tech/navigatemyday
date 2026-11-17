/// Why the last calendar refresh of the active source left some events stale,
/// for the Events sync banners (V-EV-21, V-SYS-4, V-SYS-5, V-SYS-11, Y6).
///
/// Derived from the last `SyncOutcome` by `Events.syncStatus`. When several
/// calendars failed for different reasons, the highest-priority kind wins:
/// [needsReauth] > [adminConsent] > [denied] > [failed], and any of those
/// beats [offline] (V-SYS-4: sync failed beats offline).
enum EventsSyncStatus {
  /// No refresh finished yet, or the last one synced every calendar. No
  /// banner.
  ok,

  /// Every failed calendar failed for lack of a connection (offline or
  /// timeout). Warning banner without an action (V-SYS-11); clears on the next
  /// successful refresh.
  offline,

  /// The provider session expired or was revoked, or no account is signed in.
  /// Error banner whose action opens Settings > Calendars (V-SYS-5).
  needsReauth,

  /// The provider answered 403 with the server code
  /// `admin_consent_required`. Error banner whose action opens Settings >
  /// Calendars (V-SYS-5).
  adminConsent,

  /// Access to a calendar was denied (any other 403). Error banner with Retry
  /// (V-SYS-5).
  denied,

  /// Any other sync failure (server error, invalid response, ...). Error
  /// banner with Retry (V-SYS-5).
  failed,
}
