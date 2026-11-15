// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'secure_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$secureStoreHash() => r'96dfa07db2bfff9fb4a141ac1804c29ebac8cec3';

/// The app's [SecureStore] (Keychain / Keystore).
///
/// The app root must override this with a `FlutterSecureStore`; tests
/// override it with a `FakeSecureStore`. It is not wired here because the
/// Flutter plugin cannot be imported from a Riverpod generator input (see
/// `build.yaml`). There is deliberately no in-memory default: a silent
/// fallback would lose the device id and tokens on every restart.
///
/// Copied from [secureStore].
@ProviderFor(secureStore)
final secureStoreProvider = Provider<SecureStore>.internal(
  secureStore,
  name: r'secureStoreProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$secureStoreHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SecureStoreRef = ProviderRef<SecureStore>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
