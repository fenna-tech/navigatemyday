import 'package:flutter/foundation.dart' show TargetPlatform;

import 'package:navigatemyday/data/fakes/sample_calendars.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/settings/settings_repository.dart';

/// In-memory [SettingsRepository] with the same contract as the drift one
/// (load returns the stored value or the defaults, save replaces it). Demo
/// flavor and tests only.
///
/// Set [readFailure] or [writeFailure] to make calls return that failure; a
/// failed save stores nothing. [saved] records every successful save.
class FakeSettingsRepository implements SettingsRepository {
  /// [stored] is what [load] returns; when null the repository starts like a
  /// fresh install and returns [defaults] (which become stored on load, as in
  /// the drift repository).
  FakeSettingsRepository({
    this._stored,
    AppSettings? defaults,
    this.readFailure,
    this.writeFailure,
  }) : defaults =
           defaults ??
           AppSettings.initial(
             platform: TargetPlatform.iOS,
             use24HourTime: false,
           );

  /// The demo profile: the sample calendar choices, Google as the active
  /// source and onboarding already completed, as the legacy demo started
  /// (Settings S-R40: demo defaults unchanged).
  FakeSettingsRepository.demo({
    TargetPlatform platform = TargetPlatform.iOS,
    bool use24HourTime = false,
  }) : this(
         stored:
             AppSettings.initial(
               platform: platform,
               use24HourTime: use24HourTime,
             ).copyWith(
               activeSource: CalendarSource.google,
               choicesBySource: sampleChoicesBySource,
               hasOnboarded: true,
               coachMarkSeen: true,
               assistedGroupId: sampleGroupId,
             ),
       );

  AppSettings? _stored;

  @override
  final AppSettings defaults;

  /// When set, [load] returns this failure.
  AppFailure? readFailure;

  /// When set, [save] returns this failure and stores nothing.
  AppFailure? writeFailure;

  /// Every successfully saved value, in order.
  final List<AppSettings> saved = [];

  /// How many times [load] was called.
  int loadCount = 0;

  /// What is stored now, or null on a fresh install before the first load.
  AppSettings? get stored => _stored;

  @override
  Future<Result<AppSettings, AppFailure>> load() async {
    loadCount++;
    final error = readFailure;
    if (error != null) return Err(error);
    return Ok(_stored ??= defaults);
  }

  @override
  Future<Result<void, AppFailure>> save(AppSettings settings) async {
    final error = writeFailure;
    if (error != null) return Err(error);
    _stored = settings;
    saved.add(settings);
    return const Ok(null);
  }
}
