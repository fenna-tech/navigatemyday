import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thrown by a [SecureStore] when the platform keychain/keystore cannot be
/// read or written. Repositories map it to a storage failure.
class SecureStoreException implements Exception {
  const SecureStoreException(this.operation, [this.cause]);

  /// `read`, `write`, `delete` or `readAll`. Never contains a key or value.
  final String operation;

  /// The underlying error, for logs only.
  final Object? cause;

  @override
  String toString() => 'SecureStoreException($operation)';
}

/// Key-value storage for secrets (device id, per-group tokens). Backed by the
/// iOS Keychain / Android Keystore in the app and by memory in tests.
///
/// Implementations throw [SecureStoreException] on platform errors.
abstract interface class SecureStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  /// Every stored entry.
  Future<Map<String, String>> readAll();
}

/// [SecureStore] on `flutter_secure_storage` (Keychain / Keystore).
///
/// iOS items are `kSecAttrAccessibleAfterFirstUnlock` so tokens stay readable
/// for a sync after the device was unlocked once. Android uses the plugin
/// defaults.
class FlutterSecureStore implements SecureStore {
  const FlutterSecureStore([
    this._storage = const FlutterSecureStorage(
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    ),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) =>
      _guard('read', () => _storage.read(key: key));

  @override
  Future<void> write(String key, String value) =>
      _guard('write', () => _storage.write(key: key, value: value));

  @override
  Future<void> delete(String key) =>
      _guard('delete', () => _storage.delete(key: key));

  @override
  Future<Map<String, String>> readAll() =>
      _guard('readAll', () => _storage.readAll());

  Future<T> _guard<T>(String operation, Future<T> Function() action) async {
    try {
      return await action();
    } on SecureStoreException {
      rethrow;
    } catch (e) {
      throw SecureStoreException(operation, e);
    }
  }
}
