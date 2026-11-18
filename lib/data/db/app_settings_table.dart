import 'package:drift/drift.dart';

/// The only `id` the [StoredSettings] table accepts.
const int kStoredSettingsRowId = 1;

/// The user's settings (Settings spec S-R43): exactly one row, `id = 1`.
///
/// Enums are stored by `name` as plain text; the repository reads an unknown
/// name as that field's default, so a removed or renamed value never breaks
/// startup. Calendar choices are one JSON object (source name to
/// `{primaryId, extraIds}`). Calendars and OS permissions are not stored.
///
/// The row class is `StoredSettingsRow`; the domain model is `AppSettings`.
@DataClassName('StoredSettingsRow')
class StoredSettings extends Table {
  @override
  String get tableName => 'app_settings';

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];

  /// Always [kStoredSettingsRowId]. No SQL default: SQLite ignores a DEFAULT
  /// on an `INTEGER PRIMARY KEY` and assigns the next rowid instead, which the
  /// CHECK would reject, so the repository always writes it.
  IntColumn get id => integer()();

  TextColumn get defaultTravelMode =>
      text().withDefault(const Constant('driving'))();

  /// Platform dependent, so the repository always writes it.
  TextColumn get mapsApp => text()();

  /// Speak the destination when navigation starts. Off by default, also for
  /// existing databases (added in schema v4).
  BoolColumn get announceDestination =>
      boolean().withDefault(const Constant(false))();

  /// Open Maps straight into guidance. Off by default, also for existing
  /// databases (added in schema v11).
  BoolColumn get autoStartNavigation =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get leaveByReminders =>
      boolean().withDefault(const Constant(true))();

  /// Minutes before the leave-by time that the reminder fires. Default 10, also
  /// for existing databases (added in schema v5).
  IntColumn get leaveByLeadMinutes =>
      integer().withDefault(const Constant(10))();

  /// Platform dependent, so the repository always writes it.
  TextColumn get activeSource => text()();

  /// JSON, see the class comment.
  TextColumn get calendarChoices => text().withDefault(const Constant('{}'))();

  /// JSON object `{ "<CalendarSource.name>": "<calendarId>" }`: the calendar
  /// a new event is created in (V-SET-10, added in schema v9). Read through
  /// `resolveDefaultCalendarId`, so a stale id is harmless. Backfilled from
  /// each source's `primaryId` in the v8 -> v9 migration.
  TextColumn get defaultCalendarIds =>
      text().withDefault(const Constant('{}'))();

  BoolColumn get assistedCareEnabled =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get simpleDisplay => boolean().withDefault(const Constant(true))();

  BoolColumn get showLaterToday =>
      boolean().withDefault(const Constant(true))();

  TextColumn get assistedGroupId => text().nullable()();

  TextColumn get themePreference =>
      text().withDefault(const Constant('system'))();

  /// v2 colour scheme by name. Default `earth`, also for existing databases
  /// (added in schema v6).
  TextColumn get colorScheme => text().withDefault(const Constant('earth'))();

  /// Taken from the OS clock format on first launch, so the repository always
  /// writes it.
  BoolColumn get use24HourTime => boolean()();

  BoolColumn get showPageBar => boolean().withDefault(const Constant(false))();

  BoolColumn get alwaysShowNavigation =>
      boolean().withDefault(const Constant(false))();

  BoolColumn get hasOnboarded => boolean().withDefault(const Constant(false))();

  /// The one-time Home coach mark has been shown or skipped (V-ONB-9, added
  /// in schema v10). Backfilled true for installs that had already onboarded.
  BoolColumn get coachMarkSeen =>
      boolean().withDefault(const Constant(false))();
}
