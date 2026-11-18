// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_catalog_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [CalendarCatalog] for the current flavor. Tests override it with
/// `FakeCalendarCatalog`.
///
/// In dev and prod it lists the calendars of the connected providers each
/// time `load()` runs. It does not watch `calendarAccountsProvider`: a
/// provider that shows calendars should `ref.watch(calendarAccountsProvider)`
/// next to this one (or `ref.invalidate` itself when the accounts change), so
/// the list is read again after a connect or disconnect.

@ProviderFor(calendarCatalog)
final calendarCatalogProvider = CalendarCatalogProvider._();

/// The [CalendarCatalog] for the current flavor. Tests override it with
/// `FakeCalendarCatalog`.
///
/// In dev and prod it lists the calendars of the connected providers each
/// time `load()` runs. It does not watch `calendarAccountsProvider`: a
/// provider that shows calendars should `ref.watch(calendarAccountsProvider)`
/// next to this one (or `ref.invalidate` itself when the accounts change), so
/// the list is read again after a connect or disconnect.

final class CalendarCatalogProvider
    extends
        $FunctionalProvider<CalendarCatalog, CalendarCatalog, CalendarCatalog>
    with $Provider<CalendarCatalog> {
  /// The [CalendarCatalog] for the current flavor. Tests override it with
  /// `FakeCalendarCatalog`.
  ///
  /// In dev and prod it lists the calendars of the connected providers each
  /// time `load()` runs. It does not watch `calendarAccountsProvider`: a
  /// provider that shows calendars should `ref.watch(calendarAccountsProvider)`
  /// next to this one (or `ref.invalidate` itself when the accounts change), so
  /// the list is read again after a connect or disconnect.
  CalendarCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'calendarCatalogProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$calendarCatalogHash();

  @$internal
  @override
  $ProviderElement<CalendarCatalog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CalendarCatalog create(Ref ref) {
    return calendarCatalog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CalendarCatalog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CalendarCatalog>(value),
    );
  }
}

String _$calendarCatalogHash() => r'f77966e0da75fb9bd1e8ba23d8cd26e8a7843bbb';
