// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_providers_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The calendar providers for the current flavor and platform. Kept alive for
/// the session: they hold the sign-in session state and the calendar lists.

@ProviderFor(calendarProviders)
final calendarProvidersProvider = CalendarProvidersProvider._();

/// The calendar providers for the current flavor and platform. Kept alive for
/// the session: they hold the sign-in session state and the calendar lists.

final class CalendarProvidersProvider
    extends
        $FunctionalProvider<
          Map<CalendarSource, CalendarProvider>,
          Map<CalendarSource, CalendarProvider>,
          Map<CalendarSource, CalendarProvider>
        >
    with $Provider<Map<CalendarSource, CalendarProvider>> {
  /// The calendar providers for the current flavor and platform. Kept alive for
  /// the session: they hold the sign-in session state and the calendar lists.
  CalendarProvidersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'calendarProvidersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$calendarProvidersHash();

  @$internal
  @override
  $ProviderElement<Map<CalendarSource, CalendarProvider>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<CalendarSource, CalendarProvider> create(Ref ref) {
    return calendarProviders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<CalendarSource, CalendarProvider> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Map<CalendarSource, CalendarProvider>>(value),
    );
  }
}

String _$calendarProvidersHash() => r'be0f32346b7577eb18f3f90c849c06e44d0d870a';
