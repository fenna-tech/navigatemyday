// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'events_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The events data source for the current flavor.
///
/// The demo seed is built from [sessionNowProvider], the same instant the
/// Events "now" uses, so the sample dates and "now" cannot differ. In memory
/// only: recreated (empty, or freshly seeded) whenever nothing listens any
/// more, like the old `AppShell`-owned controller.

@ProviderFor(eventsRepository)
final eventsRepositoryProvider = EventsRepositoryProvider._();

/// The events data source for the current flavor.
///
/// The demo seed is built from [sessionNowProvider], the same instant the
/// Events "now" uses, so the sample dates and "now" cannot differ. In memory
/// only: recreated (empty, or freshly seeded) whenever nothing listens any
/// more, like the old `AppShell`-owned controller.

final class EventsRepositoryProvider
    extends
        $FunctionalProvider<
          EventsRepository,
          EventsRepository,
          EventsRepository
        >
    with $Provider<EventsRepository> {
  /// The events data source for the current flavor.
  ///
  /// The demo seed is built from [sessionNowProvider], the same instant the
  /// Events "now" uses, so the sample dates and "now" cannot differ. In memory
  /// only: recreated (empty, or freshly seeded) whenever nothing listens any
  /// more, like the old `AppShell`-owned controller.
  EventsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'eventsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$eventsRepositoryHash();

  @$internal
  @override
  $ProviderElement<EventsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EventsRepository create(Ref ref) {
    return eventsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EventsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EventsRepository>(value),
    );
  }
}

String _$eventsRepositoryHash() => r'b6399692f5b6c880f21568f2c1ce872eacd9c9c0';
