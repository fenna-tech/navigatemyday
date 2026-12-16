import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

/// Loads the Groups data Assisted Care shows (AC-R27) and clears a stale
/// assisted group (AC-R28).
///
/// [ensureSynced] runs one `restoreIfEmptyThenSync()` per app launch (the
/// first call; later calls do nothing); [refresh] runs `syncAll()` (pull to
/// refresh). Neither throws: failures are logged and the loaded data stays;
/// there is no banner. The state is true once the launch sync was started.
class AssistedCareSync extends Notifier<bool> {
  @override
  bool build() => false;

  /// The first time it is shown after launch (single-flight, G-R51).
  Future<void> ensureSynced() async {
    if (state) return;
    state = true;
    await _run(
      () => ref.read(groupsNotifierProvider.notifier).restoreIfEmptyThenSync(),
    );
  }

  /// Pull-to-refresh.
  Future<void> refresh() =>
      _run(() => ref.read(groupsNotifierProvider.notifier).syncAll());

  Future<void> _run(Future<Object?> Function() sync) async {
    try {
      final failure = await sync();
      if (!ref.mounted) return;
      if (failure != null) {
        debugPrint('Assisted Care group sync failed: $failure');
        return;
      }
      _clearStaleGroupId();
    } on Object catch (error) {
      debugPrint('Assisted Care group sync failed: ${error.runtimeType}');
    }
  }

  /// After a clean sync, an assisted group the user no longer belongs to is
  /// cleared (AC-R28). Never runs before a clean sync.
  void _clearStaleGroupId() {
    final groups = ref.read(groupsNotifierProvider);
    if (!groups.hasSyncedOnce || groups.syncFailure != null) return;
    final id = ref.read(settingsNotifierProvider).assistedGroupId;
    if (id == null || groups.groups.any((g) => g.id == id)) return;
    ref.read(settingsNotifierProvider.notifier).setAssistedGroupId(null);
  }
}

/// The [AssistedCareSync] provider. Kept alive for the session.
final assistedCareSyncProvider = NotifierProvider<AssistedCareSync, bool>(
  AssistedCareSync.new,
);
