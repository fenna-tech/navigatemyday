// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'secure_store_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [SecureStore] (Keychain / Keystore).
///
/// The app root must override this with a `FlutterSecureStore`; tests
/// override it with a `FakeSecureStore`. It is not wired here because the
/// Flutter plugin cannot be imported from a Riverpod generator input (see
/// `build.yaml`). There is deliberately no in-memory default: a silent
/// fallback would lose the device id and tokens on every restart.

@ProviderFor(secureStore)
final secureStoreProvider = SecureStoreProvider._();

/// The app's [SecureStore] (Keychain / Keystore).
///
/// The app root must override this with a `FlutterSecureStore`; tests
/// override it with a `FakeSecureStore`. It is not wired here because the
/// Flutter plugin cannot be imported from a Riverpod generator input (see
/// `build.yaml`). There is deliberately no in-memory default: a silent
/// fallback would lose the device id and tokens on every restart.

final class SecureStoreProvider
    extends $FunctionalProvider<SecureStore, SecureStore, SecureStore>
    with $Provider<SecureStore> {
  /// The app's [SecureStore] (Keychain / Keystore).
  ///
  /// The app root must override this with a `FlutterSecureStore`; tests
  /// override it with a `FakeSecureStore`. It is not wired here because the
  /// Flutter plugin cannot be imported from a Riverpod generator input (see
  /// `build.yaml`). There is deliberately no in-memory default: a silent
  /// fallback would lose the device id and tokens on every restart.
  SecureStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureStoreHash();

  @$internal
  @override
  $ProviderElement<SecureStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SecureStore create(Ref ref) {
    return secureStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecureStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecureStore>(value),
    );
  }
}

String _$secureStoreHash() => r'96dfa07db2bfff9fb4a141ac1804c29ebac8cec3';
