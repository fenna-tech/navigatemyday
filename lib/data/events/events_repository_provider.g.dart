// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'events_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$eventsRepositoryHash() => r'b6399692f5b6c880f21568f2c1ce872eacd9c9c0';

/// The events data source for the current flavor.
///
/// The demo seed is built from [sessionNowProvider], the same instant the
/// Events "now" uses, so the sample dates and "now" cannot differ. In memory
/// only: recreated (empty, or freshly seeded) whenever nothing listens any
/// more, like the old `AppShell`-owned controller.
///
/// Copied from [eventsRepository].
@ProviderFor(eventsRepository)
final eventsRepositoryProvider = AutoDisposeProvider<EventsRepository>.internal(
  eventsRepository,
  name: r'eventsRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$eventsRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef EventsRepositoryRef = AutoDisposeProviderRef<EventsRepository>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
