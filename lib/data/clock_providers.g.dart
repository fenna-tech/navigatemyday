// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clock_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [Clock]: the device's wall clock. Tests override it with a
/// `FixedClock`.

@ProviderFor(clock)
final clockProvider = ClockProvider._();

/// The app's [Clock]: the device's wall clock. Tests override it with a
/// `FixedClock`.

final class ClockProvider extends $FunctionalProvider<Clock, Clock, Clock>
    with $Provider<Clock> {
  /// The app's [Clock]: the device's wall clock. Tests override it with a
  /// `FixedClock`.
  ClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clockHash();

  @$internal
  @override
  $ProviderElement<Clock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Clock create(Ref ref) {
    return clock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Clock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Clock>(value),
    );
  }
}

String _$clockHash() => r'55214d6539f7396a3ae1aa23b06eea79fdac0ebe';

/// "Now" read once from [clockProvider] when the session starts, and shared
/// so the demo seed data and the initial Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime).
/// It does not move; [currentNowProvider] is the "now" that is refreshed.

@ProviderFor(sessionNow)
final sessionNowProvider = SessionNowProvider._();

/// "Now" read once from [clockProvider] when the session starts, and shared
/// so the demo seed data and the initial Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime).
/// It does not move; [currentNowProvider] is the "now" that is refreshed.

final class SessionNowProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// "Now" read once from [clockProvider] when the session starts, and shared
  /// so the demo seed data and the initial Events "now" always agree.
  ///
  /// Held for as long as something listens (Events: the `AppShell`'s lifetime).
  /// It does not move; [currentNowProvider] is the "now" that is refreshed.
  SessionNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionNowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionNowHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return sessionNow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$sessionNowHash() => r'be657b6f5c19d1dced80906124ca5991a9c6d40d';

/// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
/// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
/// the app resumes and at local midnight. The window, the Today/Tomorrow
/// labels and the editor defaults follow it.
///
/// Refreshing does not touch [sessionNowProvider], so the demo seed data is
/// not rebuilt.

@ProviderFor(CurrentNow)
final currentNowProvider = CurrentNowProvider._();

/// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
/// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
/// the app resumes and at local midnight. The window, the Today/Tomorrow
/// labels and the editor defaults follow it.
///
/// Refreshing does not touch [sessionNowProvider], so the demo seed data is
/// not rebuilt.
final class CurrentNowProvider extends $NotifierProvider<CurrentNow, DateTime> {
  /// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
  /// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
  /// the app resumes and at local midnight. The window, the Today/Tomorrow
  /// labels and the editor defaults follow it.
  ///
  /// Refreshing does not touch [sessionNowProvider], so the demo seed data is
  /// not rebuilt.
  CurrentNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentNowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentNowHash();

  @$internal
  @override
  CurrentNow create() => CurrentNow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$currentNowHash() => r'5d2d1ae9638ac1bbeb8055f6605d7e1020c56220';

/// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
/// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
/// the app resumes and at local midnight. The window, the Today/Tomorrow
/// labels and the editor defaults follow it.
///
/// Refreshing does not touch [sessionNowProvider], so the demo seed data is
/// not rebuilt.

abstract class _$CurrentNow extends $Notifier<DateTime> {
  DateTime build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime, DateTime>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime, DateTime>,
              DateTime,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
