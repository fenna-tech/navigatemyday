// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendars_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$calendarsBySourceHash() => r'13f249cdec8679579f4599466ec678c32fccd237';

/// The calendars available per source, loaded once from
/// [calendarCatalogProvider] (Settings S-R39).
///
/// Empty until loaded, and empty when the catalog fails (the pickers then
/// show no calendars, and a stored choice is left alone, S-R29). Outside the
/// demo profile the catalog is empty.
///
/// Copied from [calendarsBySource].
@ProviderFor(calendarsBySource)
final calendarsBySourceProvider =
    FutureProvider<Map<CalendarSource, List<CalendarInfo>>>.internal(
      calendarsBySource,
      name: r'calendarsBySourceProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$calendarsBySourceHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef CalendarsBySourceRef =
    FutureProviderRef<Map<CalendarSource, List<CalendarInfo>>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
