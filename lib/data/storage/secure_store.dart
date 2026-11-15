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
