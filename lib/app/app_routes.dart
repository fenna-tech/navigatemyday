/// Route paths of the v2 shell (V-NAV, `docs/design/v2/spec.md` section 2.1).
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String places = '/places';
  static const String home = '/home';
  static const String events = '/events';
  static const String settings = '/home/settings';
  static const String groups = '/home/settings/groups';
  static const String settingsNavigation = '/home/settings/navigation';
  static const String settingsReminders = '/home/settings/reminders';
  static const String settingsCalendars = '/home/settings/calendars';
  static const String settingsCalendarPicker =
      '/home/settings/calendars/choose';
  static const String settingsAssistedCare = '/home/settings/assisted-care';
  static const String settingsAppearance = '/home/settings/appearance';
  static const String settingsAbout = '/home/settings/about';
  static String groupDetail(String groupId) => '$groups/$groupId';
  static String eventReminder(String id) => '/events/$id';
  static String homeEventReminder(String id) => '/home/event/$id';
  static String join(String code) => '/join/$code';
}
