import 'dart:math';

import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

/// The install's device id (`X-Device-Id`): a random UUID v4 created on first
/// use, kept in secure storage under [storageKey] and never regenerated.
///
/// Every [DeviceIdStore] on the same [SecureStore] shares one load, so two
/// clients asking at once on a first launch get the same new id instead of
/// each writing their own.
///
/// If storage cannot be read or written, [get] throws
/// [SecureStoreException] and nothing is cached, so a later call retries.
class DeviceIdStore {
  DeviceIdStore(this._store, {this._random});

  static const storageKey = 'nmd.deviceID';

  /// The load in flight or done, per secure store.
  static final Expando<Future<String>> _loads = Expando('nmd.deviceID');

  final SecureStore _store;
  final Random? _random;

  Future<String> get() {
    final pending = _loads[_store] ??= _load();
    return pending.catchError((Object error) {
      if (identical(_loads[_store], pending)) _loads[_store] = null;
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
