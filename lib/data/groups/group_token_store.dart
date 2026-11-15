import 'package:navigatemyday/data/storage/secure_store.dart';

/// Per-group bearer tokens in secure storage, under `nmd.token.<groupId>`.
/// Tokens are only ever read from and written to the [SecureStore]; they are
/// never kept in app state or logged.
class GroupTokenStore {
  const GroupTokenStore(this._store);

  static const keyPrefix = 'nmd.token.';

  final SecureStore _store;

  static String keyFor(String groupId) => '$keyPrefix$groupId';

  Future<String?> read(String groupId) => _store.read(keyFor(groupId));

  Future<void> write(String groupId, String token) =>
      _store.write(keyFor(groupId), token);

  Future<void> delete(String groupId) => _store.delete(keyFor(groupId));

  /// `{groupId: token}` for every stored token.
  Future<Map<String, String>> readAll() async {
    final all = await _store.readAll();
    return {
      for (final entry in all.entries)
        if (entry.key.startsWith(keyPrefix) && entry.value.isNotEmpty)
          entry.key.substring(keyPrefix.length): entry.value,
    };
  }
}
