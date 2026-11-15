import 'dart:math';

import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

/// The install's device id (`X-Device-Id`): a random UUID v4 created on first
/// use, kept in secure storage under [storageKey] and never regenerated.
///
/// If storage cannot be read or written, [get] throws
/// [SecureStoreException] and nothing is cached, so a later call retries.
class DeviceIdStore {
  DeviceIdStore(this._store, {this._random});

  static const storageKey = 'nmd.deviceID';

  final SecureStore _store;
  final Random? _random;
  Future<String>? _pending;

  Future<String> get() {
    final pending = _pending ??= _load();
    return pending.catchError((Object error) {
      _pending = null;
      throw error;
    });
  }

  Future<String> _load() async {
    final existing = await _store.read(storageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = uuidV4(_random);
    await _store.write(storageKey, created);
    return created;
  }
}
