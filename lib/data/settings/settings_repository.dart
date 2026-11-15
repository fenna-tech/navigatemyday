import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';

/// The user's persisted settings and the onboarding flag (Settings spec
/// section 6, S-R42 to S-R44).
///
/// Never throws: storage errors come back as [AppFailure.storage].
abstract interface class SettingsRepository {
  /// The settings of a fresh install (S-R2): `hasOnboarded` false, Maps and
  /// calendar source for the platform, 24-hour from the OS clock format.
  /// Used when [load] fails (S-R6).
  AppSettings get defaults;

  /// Reads the stored settings once at startup (S-R6).
  ///
  /// When nothing is stored yet the [defaults] are returned and stored, so the
  /// 24-hour default taken from the OS on first launch is kept from then on
  /// (Q15). A stored value that is unknown or impossible on this platform
  /// reads as the default for that field (S-R31, S-R43).
  Future<Result<AppSettings, AppFailure>> load();

  /// Writes [settings] through to storage (S-R42), replacing what was stored.
  ///
  /// Call it once per change. On failure the caller keeps its in-memory value
  /// (S-R44); the failure is for logging, not for the user (Q19).
  Future<Result<void, AppFailure>> save(AppSettings settings);
}

extension SettingsRepositoryStartup on SettingsRepository {
  /// [load], or [SettingsRepository.defaults] when it fails (S-R6, Q5): the
  /// app starts anyway, and a failed first read means the user sees onboarding
  /// again (safe).
  Future<AppSettings> loadOrDefaults() async {
    final result = await load();
    return result.valueOrNull ?? defaults;
  }
}
