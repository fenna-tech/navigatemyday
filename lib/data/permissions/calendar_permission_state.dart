/// System authorization states for calendar access. Not persisted: it comes
/// from the [PermissionService] each time. Labels are localized in the UI
/// layer.
enum CalendarPermissionState { fullAccess, writeOnly, denied, notDetermined }
