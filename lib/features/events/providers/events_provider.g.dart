// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'events_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$eventsHash() => r'0c72382b1bd226ea9e462818b24ff834b3e62197';

/// Events state: the stored events (unmodifiable, insertion order), plus the
/// derived views and mutations the Events screens use.
///
/// Events come from [eventsRepositoryProvider]. "Now" comes from
/// [currentNowProvider], refreshed on app resume and at local midnight
/// (R28); the notifier rebuilds when it changes. ETAs are derived on
/// read from [etaEstimatorProvider] ([etaMinutes]), never stored.
///
/// The getters ([events], [groupedEvents], [etaMinutes], ...) read the
/// snapshot taken by the last build or `_reload` (`state`), not the
/// repository; every mutation reloads that snapshot before notifying.
///
/// Listeners are notified on every successful mutation and on every settings
/// change (R7): the notifier listens to [settingsNotifierProvider] and
/// reloads, and likewise when the calendar catalog finishes loading.
///
/// Copied from [Events].
@ProviderFor(Events)
final eventsProvider =
    AutoDisposeNotifierProvider<Events, List<CalendarEvent>>.internal(
      Events.new,
      name: r'eventsProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$eventsHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$Events = AutoDisposeNotifier<List<CalendarEvent>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
