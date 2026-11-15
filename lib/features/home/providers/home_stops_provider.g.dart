// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_stops_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$homeStopsHash() => r'0bbf97aa46805d8d6c02b502fc4d9f029b2ba3cf';

/// Home's Next Up stops, derived from [eventsProvider] (H-R1).
///
/// Same calendar selection as Events (H-R2); today's timed events that have
/// not ended (end-exclusive, H-R3, H-R6) with an address (H-R7); no all-day
/// (H-R4) or multi-day (H-R5) events; ordered by start, end, title
/// (case-insensitive), then id (H-R9). Recomputed when events, settings or
/// "now" change (H-R11, H-R12). Empty while calendar access is not full
/// (H-R31).
///
/// Copied from [homeStops].
@ProviderFor(homeStops)
final homeStopsProvider = AutoDisposeProvider<HomeStopsState>.internal(
  homeStops,
  name: r'homeStopsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$homeStopsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef HomeStopsRef = AutoDisposeProviderRef<HomeStopsState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
