import 'package:navigatemyday/data/storage/secure_store.dart';

/// In-memory [SecureStore] for tests and the demo flavor. Can simulate a
/// broken keychain.
class FakeSecureStore implements SecureStore {
  FakeSecureStore([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  /// When true, every operation throws [SecureStoreException].
  bool failAll = false;

  /// When true, [write] throws [SecureStoreException] (reads still work).
  bool failWrites = false;

  /// Snapshot of the stored entries.
  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  Future<String?> read(String key) async {
    if (failAll) throw const SecureStoreException('read');
    return _values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failAll || failWrites) throw const SecureStoreException('write');
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failAll) throw const SecureStoreException('delete');
    _values.remove(key);
  }

  @override
  Future<Map<String, String>> readAll() async {
    if (failAll) throw const SecureStoreException('readAll');
    return Map.of(_values);
  }
}
