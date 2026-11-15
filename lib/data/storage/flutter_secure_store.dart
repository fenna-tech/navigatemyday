import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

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
