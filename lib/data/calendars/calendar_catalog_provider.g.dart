// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_catalog_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$calendarCatalogHash() => r'f77966e0da75fb9bd1e8ba23d8cd26e8a7843bbb';

/// The [CalendarCatalog] for the current flavor. Tests override it with
/// `FakeCalendarCatalog`.
///
/// In dev and prod it lists the calendars of the connected providers each
/// time `load()` runs. It does not watch `calendarAccountsProvider`: a
/// provider that shows calendars should `ref.watch(calendarAccountsProvider)`
/// next to this one (or `ref.invalidate` itself when the accounts change), so
/// the list is read again after a connect or disconnect.
///
/// Copied from [calendarCatalog].
@ProviderFor(calendarCatalog)
final calendarCatalogProvider = Provider<CalendarCatalog>.internal(
  calendarCatalog,
  name: r'calendarCatalogProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$calendarCatalogHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef CalendarCatalogRef = ProviderRef<CalendarCatalog>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
