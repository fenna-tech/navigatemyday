// TODO(M5): move to lib/l10n/*.arb

/// User-facing strings added to the Events feature before l10n exists (M5).
///
/// Only strings introduced since the M2 UI changes live here; older literals
/// stay where they are until M5 moves everything to `.arb` files.
abstract final class EventsStrings {
  /// Permission empty state title when access was never asked (R26, D5).
  static const permissionNotDeterminedTitle = 'Allow calendar access';

  /// Permission empty state body when access was never asked (R26, D5).
  static const permissionNotDeterminedBody =
      'NavigateMyDay needs your calendar to show upcoming events.';

  /// Permission empty state action when access was never asked (R26, D5).
  static const permissionAllowAction = 'Allow';

  /// Permission empty state text for write-only access (R26, D5).
  static const permissionWriteOnlyMessage =
      'Write-only calendar access. Cannot read upcoming events.';

  /// Permission empty state text when access was denied (R26, D5).
  static const permissionDeniedMessage =
      'Calendar access denied. Tap Fix to enable access.';

  /// Permission empty state action for write-only or denied access (R26, D5).
  static const permissionFixAction = 'Fix';

  /// Delete confirmation title (R38, D7).
  static const deleteConfirmTitle = 'Delete event?';

  /// Delete confirmation body for the event titled [title] (R38, D7).
  static String deleteConfirmBody(String title) =>
      'This removes "$title" from your calendar.';

  /// Delete confirmation: keep the event (R38, D7).
  static const deleteConfirmCancel = 'Cancel';

  /// Delete confirmation: delete the event (R38, D7).
  static const deleteConfirmDelete = 'Delete';
}
