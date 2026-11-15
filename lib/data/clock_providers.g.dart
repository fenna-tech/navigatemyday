// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clock_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$clockHash() => r'55214d6539f7396a3ae1aa23b06eea79fdac0ebe';

/// The app's [Clock]: the device's wall clock. Tests override it with a
/// `FixedClock`.
///
/// Copied from [clock].
@ProviderFor(clock)
final clockProvider = Provider<Clock>.internal(
  clock,
  name: r'clockProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$clockHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ClockRef = ProviderRef<Clock>;
String _$sessionNowHash() => r'be657b6f5c19d1dced80906124ca5991a9c6d40d';

/// "Now" read once from [clockProvider] when the session starts, and shared
/// so the demo seed data and the initial Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime).
/// It does not move; [currentNowProvider] is the "now" that is refreshed.
///
/// Copied from [sessionNow].
@ProviderFor(sessionNow)
final sessionNowProvider = AutoDisposeProvider<DateTime>.internal(
  sessionNow,
  name: r'sessionNowProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$sessionNowHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SessionNowRef = AutoDisposeProviderRef<DateTime>;
String _$currentNowHash() => r'5d2d1ae9638ac1bbeb8055f6605d7e1020c56220';

/// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
/// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
/// the app resumes and at local midnight. The window, the Today/Tomorrow
/// labels and the editor defaults follow it.
///
/// Refreshing does not touch [sessionNowProvider], so the demo seed data is
/// not rebuilt.
///
/// Copied from [CurrentNow].
@ProviderFor(CurrentNow)
final currentNowProvider =
    AutoDisposeNotifierProvider<CurrentNow, DateTime>.internal(
      CurrentNow.new,
      name: r'currentNowProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$currentNowHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$CurrentNow = AutoDisposeNotifier<DateTime>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
