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

/// "Now" read once from [clockProvider] and shared, so the demo seed data and
/// the Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime),
/// so "now" is captured once per shell, as before (R28, pinned as-is).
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
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
