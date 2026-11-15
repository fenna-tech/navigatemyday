// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'events_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$eventsHash() => r'd4b043b61453cac4de8089dcb734ce1885635c75';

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
/// Listeners are notified on every successful mutation and on every
/// [SettingsController] notification (R7); the notifier listens to the
/// controller itself so the notification is synchronous, as before.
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
