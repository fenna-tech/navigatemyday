// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_providers_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$calendarProvidersHash() => r'be0f32346b7577eb18f3f90c849c06e44d0d870a';

/// The calendar providers for the current flavor and platform. Kept alive for
/// the session: they hold the sign-in session state and the calendar lists.
///
/// Copied from [calendarProviders].
@ProviderFor(calendarProviders)
final calendarProvidersProvider =
    Provider<Map<CalendarSource, CalendarProvider>>.internal(
      calendarProviders,
      name: r'calendarProvidersProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$calendarProvidersHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef CalendarProvidersRef =
    ProviderRef<Map<CalendarSource, CalendarProvider>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
